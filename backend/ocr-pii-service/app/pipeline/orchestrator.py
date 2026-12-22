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
from app.pipeline.rows import ReconstructedRow, build_rows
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
    "image_low_resolution",
    "partial_unreadable_regions",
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


_MED_HEADER_RES = [
    re.compile(p) for p in (
        r"\blaboratory\s+report\b", r"\blab\s+report\b", r"\bpathology\b",
        r"\bhaematology\b", r"\bhematology\b", r"\bbiochemistry\b", r"\bmicrobiology\b",
        r"\bdiagnostics?\b", r"\bmedical\s+cent(?:re|er)\b", r"\bhospital\b",
        r"\basiri\b", r"\bnawaloka\b", r"\bdurdans\b", r"\bhemas\b", r"\blanka\s+hospitals\b",
        r"\bninewells\b", r"\bsuwasewana\b", r"\bmelsta\b", r"\bmedihelp\b", r"\bceymed\b", r"\boasis\b",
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
        overexposure/too-light, faded/low-contrast, glare, or weak OCR confidence triggers a
        definite 'retake_required'."""
    for p in page_diagnostics:
        if p.method == "digital_pdf":
            continue

        reasons: list[str] = []
        w_set = set(p.warnings)
        pr_reasons = {r.reason for r in p.problem_regions}

        if "image_blurry" in w_set or "localized_blur" in pr_reasons:
            reasons.append("photo is blurry or out of focus")
        if "image_low_light" in w_set or "localized_shadow" in pr_reasons:
            reasons.append("photo is too dark or has shadows")
        if "image_too_light" in w_set or "flash_glare" in pr_reasons:
            reasons.append("photo is too light or has flash glare")
        if "image_low_contrast" in w_set or "localized_faded" in pr_reasons:
            reasons.append("text is faded or low contrast")
        if "image_low_resolution" in w_set:
            reasons.append("image resolution is too low")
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
    include_dev_details: bool | None = None,
) -> dict[str, Any]:
    """Run ingestion, quality gating, and Presidio PII anonymization. Returns AI payload + diagnostics."""
    timings: dict[str, float] = {}
    t_total = time.perf_counter()
    dev_details = include_previews if include_dev_details is None else include_dev_details

    report_hash = compute_report_hash(data)

    # Stage 1 & 2: Ingest (PyMuPDF native + universal graphic headers for digital PDFs; Azure DI for photos/scans)
    t0 = time.perf_counter()
    file_type, ingested_pages = ingest_document(
        data,
        pdf_password=pdf_password,
        include_preview=include_previews,
    )
    timings["ingest_and_ocr_ms"] = round((time.perf_counter() - t0) * 1000, 1)

    t1 = time.perf_counter()
    all_raw_rows: list[str] = []
    per_page_rows: list[tuple[Any, list[ReconstructedRow], float]] = []
    page_diagnostics: list[PageDiagnostic] = []
    all_warnings: list[str] = []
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
            page_conf = (
                round(sum(t.conf for t in page.tokens) / len(page.tokens), 3)
                if page.tokens and not is_digital
                else (1.0 if is_digital else 0.90)
            )
            reconstructed = [
                ReconstructedRow(
                    page=page.page_number,
                    row_index=i,
                    text=txt,
                    confidence=page_conf,
                    tokens=[],
                    column_group=0,
                )
                for i, txt in enumerate(page.layout_rows)
            ]
        else:
            reconstructed = build_rows(
                page.tokens,
                page=page.page_number,
                page_width=page.width,
                is_digital=is_digital,
            )
        for r in reconstructed:
            all_raw_rows.append(r.text)
        per_page_rows.append((page, reconstructed, conf_threshold))

        def _token_level(conf: float) -> str:
            if is_digital or conf >= 0.85:
                return "high"
            return "medium"

        token_boxes = [
            TokenBox(
                text=tok.text if dev_details else "",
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

    quality_decision, retake_reason = _evaluate_retake_guard(page_diagnostics)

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

    # Never build anonymized JSON rows for non-medical documents; skip in headless prod on retake
    should_mask = is_medical_report and (quality_decision == "accepted" or dev_details)
    masked_rows: list[MaskedRow] = []
    if should_mask:
        for _page, reconstructed, conf_threshold in per_page_rows:
            for r in reconstructed:
                clean_text = mask_line(r.text, extra_pii_terms=extra_pii_terms)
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

    # Build the EXACT PII-free payload sent to Frontier AI
    ai_payload = AIPayload(
        report_hash=report_hash,
        page_count=len(ingested_pages),
        quality_decision=quality_decision,  # type: ignore[arg-type]
        masked_rows=masked_rows,
    )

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
        "ai_payload": ai_payload,
        "pages": page_diagnostics,
        "raw_rows": all_raw_rows if (dev_details and is_medical_report) else [],
    }


async def run_local_pipeline(
    data: bytes,
    pdf_password: str | None = None,
    include_previews: bool = False,
    include_dev_details: bool | None = None,
) -> dict[str, Any]:
    """Run ingestion & anonymization off the FastAPI event loop, bounded by OCR_MAX_CONCURRENCY."""
    async with get_ocr_semaphore():
        return await asyncio.to_thread(
            run_local_pipeline_sync,
            data,
            pdf_password,
            include_previews,
            include_dev_details,
        )
