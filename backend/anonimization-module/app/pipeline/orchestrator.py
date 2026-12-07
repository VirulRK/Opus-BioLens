"""Master Stages 1-4 pipeline orchestrator with concurrency semaphore, SHA-256 hash,
ownership verification, Presidio masking, and exact AI payload construction."""
from __future__ import annotations

import asyncio
import hashlib
import re
import time
from typing import Any

from app.config import settings
from app.pipeline.ingest import ingest_document
from app.pipeline.masker import mask_line
from app.pipeline.ownership import verify_ownership
from app.pipeline.rows import build_rows
from app.schemas import (
    AIPayload,
    MaskedRow,
    OwnershipResult,
    PageDiagnostic,
    ProblemRegion,
    TokenBox,
)

POOR_PHOTO_WARNINGS = {"image_blurry", "image_low_light", "image_low_contrast", "partial_unreadable_regions"}

# Shared concurrency gate so simultaneous heavy OCR jobs queue safely instead of crashing RAM
_ocr_semaphore: asyncio.Semaphore | None = None


def get_ocr_semaphore() -> asyncio.Semaphore:
    global _ocr_semaphore
    if _ocr_semaphore is None:
        _ocr_semaphore = asyncio.Semaphore(settings.ocr_max_concurrency)
    return _ocr_semaphore


def compute_report_hash(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _extract_local_lab_origin(raw_rows: list[str]) -> dict[str, str | None]:
    """Extract Lab Name, Report Date, Lab Address, Lab Email, and Lab Contact from raw header/footer rows."""

    known_labs = [
        "Asiri Laboratories", "Asiri Hospital Holdings PLC", "Asiri Health", "Asiri Hospital", "Asiri",
        "Nawaloka Metropolis", "Nawaloka Hospital", "Nawaloka",
        "Durdans Laboratory", "Durdans Hospital", "Durdans",
        "Lanka Hospitals Diagnostics", "Lanka Hospitals",
        "Hemas Laboratories", "Hemas Hospital", "Hemas",
        "Ninewells", "Suwasewana", "Melsta", "Medihelp", "Ceymed", "Oasis Hospital",
    ]
    lab_kw_re = re.compile(r"\b(hospital|laborator(?:y|ies)|diagnostics|medical\s*cent(?:re|er)|clinic|pathology)\b", re.I)
    # Supports "REPORT DATE & TIME : 05/06/2026 19:10", "REPORT DATE : ...", "SAMPLE DATE & TIME : ..."
    date_re = re.compile(
        r"(?:report\s*date|date\s*reported|printed\s*date|collected\s*date|collection\s*date|sample\s*date|date)"
        r"(?:\s*(?:&|and)\s*time)?(?:\s*[:\-\|]\s*|\s)+"
        r"(\d{1,2}[\/\-\.\s](?:\d{1,2}|[A-Za-z]{3,9})[\/\-\.\s]\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2})",
        re.I,
    )
    bare_date_re = re.compile(
        r"\b(\d{1,2}[\/\-\.](?:\d{1,2}|[A-Za-z]{3,9})[\/\-\.]\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2})\b"
    )
    email_re = re.compile(r"\b([A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,})\b")
    # Phone numbers ONLY (no websites): handles +94 41 439 0857 / 4390888, 0112 83 78 48, 0773 599 231, 011-4523300
    contact_re = re.compile(
        r"((?:\+94|0)(?:[\s\-]?\d){9}(?:-\d+)?(?:\s*/\s*\d{4,10})?)"
    )
    street_re = re.compile(
        r"\b(road|rd\.?|street|st\.?|mawatha|avenue|ave\.?|lane|place|narahenpita|uyanwatta|battaramulla|ragama|colombo\s*\d{2}|kandy|galle|negombo|gampaha|kurunegala|matara|nugegoda|maharagama|kotte|sri\s*lanka)\b",
        re.I,
    )
    patient_line_re = re.compile(r"\b(?:patient|pt\.?\s*name|dob|nic|age|sex|gender|ref\.?\s*by|referred\s*by|doctor|consultant)\b", re.I)

    lab_name = None
    report_date = None
    address = None
    email = None
    contacts: list[str] = []

    top_rows = raw_rows[:24]
    footer_rows = raw_rows[-8:] if len(raw_rows) > 24 else []
    banner_rows = top_rows[:16] + footer_rows

    # Pass 1: Prefer full legal/branch entity name (e.g., "Asiri Hospital Matara (Pvt) Ltd.") before shorter brand fallback
    legal_entity_re = re.compile(r"([A-Za-z][A-Za-z\s\(\)\.&]{3,65}?(?:\(Pvt\)\s*Ltd\.?|PLC|Limited|Hospitals?\s+[A-Za-z]+))", re.I)
    for line in top_rows:
        if lab_kw_re.search(line) and not patient_line_re.search(line):
            m_ent = legal_entity_re.search(line)
            if m_ent:
                lab_name = m_ent.group(1).strip(" ,|:-")
                break

    if not lab_name:
        for line in top_rows:
            low = line.lower()
            if re.search(r"\b(?:www\.|https?://)", low):
                continue
            for lab in known_labs:
                if lab.lower() in low:
                    lab_name = lab
                    break
            if lab_name:
                break

    # Pass 2: Generic hospital/lab line (excluding boilerplate titles) + Report Date
    boilerplate_re = re.compile(r"\b(?:confidential|laboratory\s*report|lab\s*report|member\s*of|standards\s*institute)\b", re.I)
    for line in top_rows:
        low = line.lower()
        if not lab_name and lab_kw_re.search(line) and not patient_line_re.search(line) and not boilerplate_re.search(line):
            lab_name = line.split("|")[0].strip(" :|-")[:72]

        # Prefer explicit REPORT DATE over SAMPLE DATE
        if not report_date and not re.search(r"\b(?:dob|birth|age)\b", low):
            if "report date" in low:
                m = date_re.search(line)
                if m:
                    report_date = m.group(1).strip()

    if not report_date:
        for line in top_rows:
            low = line.lower()
            if re.search(r"\b(?:dob|birth|age)\b", low):
                continue
            m = date_re.search(line)
            if m:
                report_date = m.group(1).strip()
                break

    if not lab_name:
        for line in top_rows[:4]:
            cand = line.split("|")[0].strip(" :|-")
            if len(cand) >= 4 and not patient_line_re.search(cand) and not re.search(r"\d{4,}", cand):
                lab_name = cand[:72]
                break
    if not report_date:
        for line in top_rows[:18]:
            if re.search(r"\b(?:dob|birth|age)\b", line, re.I):
                continue
            m = bare_date_re.search(line)
            if m:
                report_date = m.group(1).strip()
                break

    for line in banner_rows:
        if patient_line_re.search(line):
            continue
        if not email:
            em = email_re.search(line)
            if em:
                email = em.group(1).strip()
        for cm in contact_re.finditer(line):
            val = cm.group(1).strip(" |:-")
            if val and val not in contacts:
                contacts.append(val)
        if not address and street_re.search(line) and not re.search(r"\b(?:address|addr)\s*[:\-]", line, re.I):
            segs = [s.strip(" |:-") for s in line.split("|") if s.strip()]
            for s in segs:
                if street_re.search(s) and len(s) >= 10:
                    m_num = re.search(r"(?:No\.?\s*)?\d{1,4}[A-Za-z]?\s*,.*", s)
                    if m_num and lab_kw_re.search(s[: m_num.start()]):
                        address = m_num.group(0).strip(" ,|:-")[:120]
                    elif not lab_kw_re.search(s):
                        address = s[:120]
                    if address:
                        break

    return {
        "lab_name": lab_name,
        "report_date": report_date,
        "address": address,
        "email": email,
        "contact": " · ".join(contacts[:4]) if contacts else None,
    }


_MED_HEADER_RES = [
    re.compile(p) for p in (
        r"\blaboratory\s+report\b", r"\blab\s+report\b", r"\bpathology\b",
        r"\bhaematology\b", r"\bhematology\b", r"\bbiochemistry\b", r"\bmicrobiology\b",
        r"\bdiagnostics?\b", r"\bmedical\s+cent(?:re|er)\b", r"\bhospital\b",
        r"\basiri\b", r"\bnawaloka\b", r"\bdurdans\b", r"\bhemas\b", r"\blanka\s+hospitals\b",
        r"\bninewells\b", r"\bsuwasewana\b", r"\bmelsta\b", r"\bmedihelp\b",
        r"\buhid\b", r"\bbht\b", r"\bmlt\b", r"\bspecimen\b", r"\bsample\s+date\b",
        r"\breport\s+date\b", r"\breferred\s+by\b", r"\bref\.?\s*by\b", r"\bpatient\b",
    )
]
_MED_CLINICAL_RES = [
    re.compile(p) for p in (
        r"\bh[ae]?moglobin\b", r"\bwhite\s+cell\b", r"\bred\s+blood\s+cells?\b",
        r"\bneutrophils?\b", r"\blymphocytes?\b", r"\bmonocytes?\b", r"\beosinophils?\b",
        r"\bbasophils?\b", r"\bplatelets?\b", r"\bhaematocrit\b", r"\bhematocrit\b",
        r"\bcreatinine\b", r"\bcholesterol\b", r"\btriglycerides?\b", r"\bglucose\b",
        r"\bhba1c\b", r"\bbilirubin\b", r"\balbumin\b", r"\bpotassium\b", r"\bsodium\b",
        r"\bsgot\b", r"\bsgpt\b", r"\btsh\b", r"\bcrp\b", r"\besr\b", r"\bantigen\b",
        r"\bcomplete\s+blood\s+count\b", r"\bfull\s+blood\s+count\b", r"\blipid\s+profile\b",
        r"\breference\s+(?:value|range)\b", r"\btest/profile\b", r"\bserum\b", r"\bplasma\b",
        r"\burine\b", r"\bdengue\b", r"\bfasting\s+blood\b", r"\bmean\s+cell\b",
    )
]
_MED_UNIT_RES = [
    re.compile(p) for p in (
        r"\bg/dl\b", r"\bmg/dl\b", r"\bmmol/l\b", r"10\^9/l", r"10\^12/l",
        r"\bmg/l\b", r"\bmiu/l\b", r"\biu/l\b", r"\bu/l\b", r"\bmm/hr\b",
    )
]
_NON_MED_RES = [
    re.compile(p) for p in (
        r"\buniversity\s+of\b", r"\bfaculty\s+of\b", r"\bb\.?sc\.?\s*\(hons",
        r"\bmachine\s+learning\b", r"\bfeature\s+scaling\b", r"\blasso\b", r"\bridge\s+regression\b",
        r"\bcurriculum\s+vitae\b", r"\bassignment\b", r"\bsemester\b", r"\blecture\b",
        r"\bdegree\s+of\b", r"\binformation\s+technology\b",
    )
]


def classify_medical_report(raw_rows: list[str]) -> bool:
    """Identify whether an uploaded document is an actual medical/laboratory report."""
    full_text = "\n".join(raw_rows).lower()
    if not full_text.strip():
        return False

    h_hits = sum(1 for rx in _MED_HEADER_RES if rx.search(full_text))
    c_hits = sum(1 for rx in _MED_CLINICAL_RES if rx.search(full_text))
    u_hits = sum(1 for rx in _MED_UNIT_RES if rx.search(full_text))
    neg_hits = sum(1 for rx in _NON_MED_RES if rx.search(full_text))

    medical_score = h_hits + (c_hits * 2) + (u_hits * 2)
    if neg_hits >= 2 and c_hits == 0 and u_hits == 0:
        return False
    return medical_score >= 4 and (c_hits >= 1 or u_hits >= 1 or h_hits >= 3)


def _evaluate_retake_guard(
    page_diagnostics: list[PageDiagnostic],
) -> tuple[str, str | None]:
    """Flag Retake recommended ONLY when there are unreadable parts on any page."""
    if any(p.problem_regions for p in page_diagnostics):
        return "retake_required", "Retake recommended"
    return "accepted", None


def run_local_pipeline_sync(
    data: bytes,
    pdf_password: str | None = None,
    user_profile: dict[str, Any] | None = None,
    family_profiles: list[dict[str, Any]] | None = None,
    include_previews: bool = False,
) -> dict[str, Any]:
    """Run Stages 1-4 completely locally in memory via OCRia-nano-1. Returns AI payload + diagnostics."""
    timings: dict[str, float] = {}
    t_total = time.perf_counter()

    report_hash = compute_report_hash(data)

    # Stage 1 & 2: Ingest, Quality Gate, Tile Defects, OCRia-nano-1, Leftover Ink
    t0 = time.perf_counter()
    file_type, ingested_pages = ingest_document(
        data,
        pdf_password=pdf_password,
        include_preview=include_previews,
    )
    timings["ingest_and_ocr_ms"] = round((time.perf_counter() - t0) * 1000, 1)

    # Reconstruct rows per page FIRST so Stage 3 ownership can feed Stage 4 propagation
    t1 = time.perf_counter()
    all_raw_rows: list[str] = []
    per_page_rows: list[tuple[Any, list[Any], float]] = []
    page_diagnostics: list[PageDiagnostic] = []
    all_warnings: list[str] = []
    total_problem_regions = 0
    ocr_engine_used = "ocria-nano-1"

    for page in ingested_pages:
        if page.ocr_engine:
            ocr_engine_used = page.ocr_engine

        for w in page.warnings:
            if w not in all_warnings:
                all_warnings.append(w)

        is_digital = page.method == "digital_pdf"
        poor_page = bool(POOR_PHOTO_WARNINGS & set(page.warnings))
        conf_threshold = settings.poor_photo_conf_threshold if poor_page else settings.low_conf_threshold

        if page.layout_rows:
            from app.pipeline.rows import ReconstructedRow

            page_conf = (
                round(sum(t.conf for t in page.tokens) / len(page.tokens), 3)
                if page.tokens and not is_digital
                else (1.0 if is_digital else 0.90)
            )
            reconstructed = [
                ReconstructedRow(page=page.page_number, row_index=i, text=txt, confidence=page_conf, tokens=[], column_group=0)
                for i, txt in enumerate(page.layout_rows)
            ]
        else:
            reconstructed = build_rows(
                page.row_tokens or page.tokens,
                page=page.page_number,
                page_width=page.row_width or page.width,
                is_digital=is_digital,
            )
        for r in reconstructed:
            all_raw_rows.append(r.text)
        per_page_rows.append((page, reconstructed, conf_threshold))

        # 2-tier token accuracy levels: High (>=0.85 green), Medium (<0.85 yellow, merging low into medium)
        def _token_level(conf: float) -> str:
            if is_digital or conf >= 0.85:
                return "high"
            return "medium"

        token_boxes = [
            TokenBox(
                text=tok.text if include_previews else "",
                confidence=round(tok.conf, 3),
                level=_token_level(tok.conf),  # type: ignore[arg-type]
                bbox=[tok.x0, tok.y0, tok.x1, tok.y1],
            )
            for tok in page.tokens
        ]
        problem_boxes = [
            ProblemRegion(reason=pr["reason"], bbox=pr["bbox"], score=pr.get("score"))
            for pr in page.problem_regions
        ]
        total_problem_regions += len(problem_boxes)

        page_diagnostics.append(
            PageDiagnostic(
                page=page.page_number,
                method=page.method,  # type: ignore[arg-type]
                width=page.width,
                height=page.height,
                quality=page.quality,
                warnings=page.warnings,
                tokens=token_boxes,
                problem_regions=problem_boxes,
                preview_data_url=page.preview_data_url,
            )
        )

    # Medical Report Gate: identify whether this document is an actual medical/laboratory report
    is_medical_report = classify_medical_report(all_raw_rows)
    if not is_medical_report and "not_a_medical_report" not in all_warnings:
        all_warnings.append("not_a_medical_report")

    # Stage 3: Local Ownership Verification (in RAM, BEFORE masking) — skipped for non-medical documents
    t2 = time.perf_counter()
    if is_medical_report:
        ownership: OwnershipResult = verify_ownership(
            all_raw_rows,
            user_profile=user_profile,
            family_profiles=family_profiles,
        )
        if ownership.status == "mismatch_warning" and "ownership_mismatch" not in all_warnings:
            all_warnings.append("ownership_mismatch")
    else:
        ownership = OwnershipResult(
            status="unverifiable_no_header",
            extracted_fields={},
            notes=["Not a medical report — ownership extraction skipped."],
        )
    timings["ownership_ms"] = round((time.perf_counter() - t2) * 1000, 1)

    # Build per-document propagated PII terms from extracted header + authenticated profile
    extra_pii_terms: list[tuple[str, str]] = []
    ext = ownership.extracted_fields
    for src_name in (ext.get("name"), (user_profile or {}).get("name")):
        if src_name:
            for tok in str(src_name).replace(".", " ").split():
                if len(tok) >= 3:
                    extra_pii_terms.append(("PERSON", tok))
    if ext.get("nic"):
        extra_pii_terms.append(("LK_NIC", str(ext["nic"])))
    if ext.get("dob"):
        extra_pii_terms.append(("DOB", str(ext["dob"])))
    if ext.get("patient_id"):
        extra_pii_terms.append(("PATIENT_ID", str(ext["patient_id"])))

    # Stage 4: Mask every row via Presidio + label rules + document-level propagation
    masked_rows: list[MaskedRow] = []
    redaction_totals: dict[str, int] = {}
    for _page, reconstructed, conf_threshold in per_page_rows:
        for r in reconstructed:
            clean_text, found = mask_line(r.text, extra_pii_terms=extra_pii_terms)
            for k, v in found.items():
                redaction_totals[k] = redaction_totals.get(k, 0) + v
            needs_review = (r.confidence is not None) and (r.confidence < conf_threshold)
            masked_rows.append(
                MaskedRow(
                    page=r.page,
                    row_index=r.row_index,
                    column_group=r.column_group,
                    text=clean_text,
                    confidence=r.confidence,
                    needs_review=needs_review,
                )
            )

    timings["rows_and_masking_ms"] = round((time.perf_counter() - t1) * 1000, 1)
    timings["local_total_ms"] = round((time.perf_counter() - t_total) * 1000, 1)

    quality_decision, retake_reason = _evaluate_retake_guard(page_diagnostics)

    # Build the EXACT PII-free payload sent to Frontier AI (no retake_reason or warnings)
    ai_payload = AIPayload(
        report_hash=report_hash,
        page_count=len(ingested_pages),
        is_medical_report=is_medical_report,
        has_unreadable_regions=total_problem_regions > 0,
        unreadable_region_count=total_problem_regions,
        quality_decision=quality_decision,  # type: ignore[arg-type]
        redaction_counts=redaction_totals,
        masked_rows=masked_rows,
    )

    local_lab_origin = _extract_local_lab_origin(all_raw_rows) if is_medical_report else {}

    return {
        "report_hash": report_hash,
        "file_type": file_type,
        "ocr_engine": ocr_engine_used,
        "is_medical_report": is_medical_report,
        "quality_decision": quality_decision,
        "retake_reason": retake_reason,
        "timings_ms": timings,
        "warnings": all_warnings,
        "ownership": ownership,
        "local_lab_origin": local_lab_origin,
        "redaction_counts": redaction_totals,
        "ai_payload": ai_payload,
        "pages": page_diagnostics,
        "raw_rows": all_raw_rows if include_previews else [],
    }


async def run_local_pipeline(
    data: bytes,
    pdf_password: str | None = None,
    user_profile: dict[str, Any] | None = None,
    family_profiles: list[dict[str, Any]] | None = None,
    include_previews: bool = False,
) -> dict[str, Any]:
    """Run Stages 1-4 off the FastAPI event loop, bounded by OCR_MAX_CONCURRENCY."""
    async with get_ocr_semaphore():
        return await asyncio.to_thread(
            run_local_pipeline_sync,
            data,
            pdf_password,
            user_profile,
            family_profiles,
            include_previews,
        )
