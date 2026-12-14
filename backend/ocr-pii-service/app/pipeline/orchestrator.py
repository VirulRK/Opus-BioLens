"""Master pipeline orchestrator with concurrency semaphore, SHA-256 hash,
Presidio PII anonymization, strict photo clarity gating, and exact AI payload construction."""
from __future__ import annotations

import asyncio
import hashlib
import re
import time
from typing import Any

from app.config import settings
from app.pipeline.ingest import ingest_document
from app.pipeline.masker import collect_document_pii_and_context, mask_line
from app.pipeline.rows import build_rows
from app.schemas import (
    AIPayload,
    MaskedRow,
    PageDiagnostic,
    ProblemRegion,
    TokenBox,
)

POOR_PHOTO_WARNINGS = {
    "image_blurry",
    "image_low_light",
    "image_too_light",
    "image_low_contrast",
    "image_faded",
    "image_low_resolution",
    "partial_unreadable_regions",
    "unrecognized_text_regions",
}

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
    # Supports "REPORT DATE & TIME : 05/06/2026 19:10", "REPORTED TIME : 27 Oct 2025 19:57 PM", "COLLECTED TIME : ..."
    date_re = re.compile(
        r"(?:report(?:ed)?\s*(?:date|time)|date\s*reported|printed\s*(?:date|time)|collect(?:ed|ion)\s*(?:date|time)|sample\s*(?:date|time)|test\s*date|date)"
        r"(?:\s*(?:&|and)\s*time)?(?:\s*[:\-\|]\s*|\s)+"
        r"(\d{1,2}[\/\-\.\s](?:\d{1,2}|[A-Za-z]{3,9})[\/\-\.\s]\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2})",
        re.I,
    )
    bare_date_re = re.compile(
        r"\b(\d{1,2}(?:[\/\-\.]\d{1,2}[\/\-\.]|[\/\-\.\s][A-Za-z]{3,9}[\/\-\.\s])\d{2,4}|\d{4}[\/\-\.]\d{1,2}[\/\-\.]\d{1,2})\b"
    )
    email_re = re.compile(r"\b([A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,})\b")
    # Phone numbers ONLY (no websites, no NIC substrings): handles +94 41 439 0857 / 4390888, 0112 83 78 48, 0773 599 231, 011-4523300
    contact_re = re.compile(
        r"(?<!\d)((?:\+94|0)(?:[\s\-]?\d){9}(?:-\d+)?(?:\s*/\s*\d{4,10})?)(?!\d)"
    )
    street_re = re.compile(
        r"\b(road|rd\.?|street|st\.?|mawatha|avenue|ave\.?|lane|place|narahenpita|uyanwatta|battaramulla|ragama|colombo\s*\d{2}|kandy|galle|negombo|gampaha|kurunegala|matara|nugegoda|maharagama|kotte|vavuniya|jaffna|anuradhapura|badulla|ratnapura|trincomalee|batticaloa|sri\s*lanka)\b",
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

        # Prefer explicit REPORT DATE / REPORTED TIME over SAMPLE / COLLECTED TIME
        if not report_date and not re.search(r"\b(?:dob|birth|age)\b", low):
            if "report date" in low or "reported time" in low or "date reported" in low:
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
                    if m_num and (m_num.start() == 0 or lab_kw_re.search(s[: m_num.start()])):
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
    """Strict clinical quality gate:
      - Digital PDFs ('digital_pdf') ALWAYS pass quality (100% native printed text, zero false retakes).
      - Uploaded photos & scanned PDFs ('ocr') MUST be perfectly clear; any blur, darkness/shadow,
        overexposure/too-light, faded/low-contrast, glare, unreadable text, or weak OCR confidence
        triggers a definite 'retake_required'."""
    for p in page_diagnostics:
        if p.method == "digital_pdf":
            continue

        reasons: list[str] = []
        w_set = set(p.warnings)
        pr_reasons = {r.reason for r in p.problem_regions}

        if "image_blurry" in w_set or "localized_blur" in pr_reasons:
            reasons.append("photo is blurry or out of focus")
        if "image_low_light" in w_set or "localized_shadow" in pr_reasons or "dark_text_region" in pr_reasons:
            reasons.append("photo is too dark or has shadows")
        if "image_too_light" in w_set or "flash_glare" in pr_reasons:
            reasons.append("photo is too light or has flash glare")
        if "image_low_contrast" in w_set or "image_faded" in w_set or "localized_faded" in pr_reasons or "faded_text_region" in pr_reasons:
            reasons.append("text is faded or low contrast")
        if "image_low_resolution" in w_set:
            reasons.append("image resolution is too low")
        if "unrecognized_text_region" in pr_reasons or "unrecognized_text_regions" in w_set:
            reasons.append("unreadable printed text regions detected")
        if "low_confidence_region" in pr_reasons:
            reasons.append("unclear numeric values detected")

        # Token-level OCR clarity gate for uploaded photos (only crisp, high-confidence reads pass)
        if p.tokens:
            mean_conf = sum(t.confidence for t in p.tokens) / len(p.tokens)
            low_ratio = sum(1 for t in p.tokens if t.confidence < 0.80) / len(p.tokens)
            if mean_conf < 0.86 or low_ratio > 0.12:
                reasons.append("text clarity is too low for reliable medical extraction")

        if reasons:
            return "retake_required", "Retake required: " + "; ".join(reasons) + "."

    return "accepted", None


def run_local_pipeline_sync(
    data: bytes,
    pdf_password: str | None = None,
    include_previews: bool = False,
) -> dict[str, Any]:
    """Run ingestion, quality gating, and Presidio PII anonymization. Returns AI payload + diagnostics."""
    timings: dict[str, float] = {}
    t_total = time.perf_counter()

    report_hash = compute_report_hash(data)

    # Stage 1 & 2: Ingest (PyMuPDF native for digital PDFs; Azure Document Intelligence for photos/scans)
    t0 = time.perf_counter()
    file_type, ingested_pages = ingest_document(
        data,
        pdf_password=pdf_password,
        include_preview=include_previews,
    )
    timings["ingest_and_ocr_ms"] = round((time.perf_counter() - t0) * 1000, 1)

    t1 = time.perf_counter()
    all_raw_rows: list[str] = []
    per_page_rows: list[tuple[Any, list[Any], float]] = []
    page_diagnostics: list[PageDiagnostic] = []
    all_warnings: list[str] = []
    total_problem_regions = 0
    ocr_engine_used = "azure-doc-intel"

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

    # Collect in-RAM PII propagation terms + anonymized sex/age_bracket ONLY (never returned or persisted)
    extra_pii_terms, patient_context = (
        collect_document_pii_and_context(all_raw_rows)
        if is_medical_report
        else ([], {"sex": None, "age_bracket": None})
    )

    # Stage 3: Mask every row via Presidio + Sri Lankan label rules + document-level propagation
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
        "patient_context": patient_context,
        "local_lab_origin": local_lab_origin,
        "redaction_counts": redaction_totals,
        "ai_payload": ai_payload,
        "pages": page_diagnostics,
        "raw_rows": all_raw_rows if include_previews else [],
    }


async def run_local_pipeline(
    data: bytes,
    pdf_password: str | None = None,
    include_previews: bool = False,
) -> dict[str, Any]:
    """Run ingestion & anonymization off the FastAPI event loop, bounded by OCR_MAX_CONCURRENCY."""
    async with get_ocr_semaphore():
        return await asyncio.to_thread(
            run_local_pipeline_sync,
            data,
            pdf_password,
            include_previews,
        )
