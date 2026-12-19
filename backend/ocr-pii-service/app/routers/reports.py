"""REST API routes for extraction, auto-saving, saved snapshot reload, file re-attach, and Frontier AI analysis."""
from __future__ import annotations

import asyncio
import base64
import json
import mimetypes
import re
import time
from pathlib import Path
from typing import Any
from urllib.parse import quote

from fastapi import APIRouter, Depends, File, Form, UploadFile
from fastapi.responses import Response

UPLOADS_DIR = Path(__file__).resolve().parents[2] / ".local_cache" / "uploads"

from app.auth import get_current_user_id
from app.config import settings
from app.db import repo
from app.errors import ReportError
from app.pipeline.ingest import detect_file_type
from app.pipeline.orchestrator import classify_medical_report, run_local_pipeline
from app.pipeline.preprocess import decode_image, encode_preview_data_url
from app.schemas import (
    AnalysisResponse,
    BiomarkerItem,
    ConfirmReportRequest,
    ExtractResponse,
    LabOrigin,
    SavedReportResponse,
)
from app.services.ai_service import analyze_with_ai, extract_with_ai, normalize_report_date_iso

router = APIRouter(prefix="/reports", tags=["reports"])


def _render_preview_sync(data: bytes, pdf_password: str | None) -> tuple[str, list[dict[str, Any]]]:
    import fitz
    import numpy as np

    if len(data) > settings.max_file_bytes:
        raise ReportError("file_too_large", "Uploaded file exceeds the 10 MB limit.", 413)
    file_type = detect_file_type(data)
    if file_type == "unknown":
        raise ReportError("unsupported_file_type", "Unsupported file format.", 415)
    pages_out: list[dict[str, Any]] = []

    if file_type == "pdf":
        try:
            doc = fitz.open(stream=data, filetype="pdf")
        except Exception as exc:
            raise ReportError("corrupted_pdf", f"Could not open PDF: {exc}", 422) from exc
        try:
            if doc.is_encrypted:
                if not pdf_password:
                    raise ReportError("pdf_password_required", "This PDF is password-protected.", 401)
                if not doc.authenticate(pdf_password):
                    raise ReportError("pdf_invalid_password", "Incorrect PDF password.", 401)
            if len(doc) > settings.max_pdf_pages:
                raise ReportError("too_many_pages", f"PDF exceeds the {settings.max_pdf_pages}-page limit.", 422)
            for idx, page in enumerate(doc):
                pix = page.get_pixmap(dpi=150, alpha=False)
                rgb = np.frombuffer(pix.samples, dtype=np.uint8).reshape(pix.height, pix.width, 3)
                bgr = rgb[:, :, ::-1].copy()
                preview_url, _ = encode_preview_data_url(bgr)
                pages_out.append({
                    "page": idx + 1,
                    "width": pix.width,
                    "height": pix.height,
                    "preview_data_url": preview_url,
                })
        finally:
            doc.close()
    else:
        bgr = decode_image(data)
        h, w = bgr.shape[:2]
        preview_url, _ = encode_preview_data_url(bgr)
        pages_out.append({
            "page": 1,
            "width": w,
            "height": h,
            "preview_data_url": preview_url,
        })
    return file_type, pages_out


@router.post("/preview")
async def preview_report(
    file: UploadFile = File(...),
    pdf_password: str | None = Form(default=None),
    user_id: str = Depends(get_current_user_id),
) -> dict[str, Any]:
    """Fast pre-scan visual preview for any uploaded PDF or image (including HEIC/TIFF/BMP)."""
    data = await file.read()
    file_type, pages_out = await asyncio.to_thread(_render_preview_sync, data, pdf_password)
    return {
        "filename": file.filename or "uploaded_report",
        "file_type": file_type,
        "page_count": len(pages_out),
        "pages": pages_out,
    }


@router.post("/extract", response_model=ExtractResponse)
async def extract_report(
    file: UploadFile = File(...),
    pdf_password: str | None = Form(default=None),
    include_previews: bool = Form(default=False),
    auto_save: bool = Form(default=False),
    user_id: str = Depends(get_current_user_id),
) -> ExtractResponse:
    """Ingest (PyMuPDF native for digital PDFs; Azure Document Intelligence for photos/scans),
    run strict quality gate + Presidio PII anonymization, and extract structured biomarkers."""
    t_req_start = time.perf_counter()
    data = await file.read()
    allow_previews = include_previews and settings.dev_mode

    local_out = await run_local_pipeline(
        data=data,
        pdf_password=pdf_password,
        include_previews=allow_previews,
    )

    is_medical = bool(local_out.get("is_medical_report", True))
    quality_decision = local_out.get("quality_decision", "accepted")

    duplicate = repo.has_hash(user_id, local_out["report_hash"])
    if duplicate and "duplicate_report" not in local_out["warnings"]:
        local_out["warnings"].append("duplicate_report")

    t_ai = time.perf_counter()
    # Hard safety gate: NEVER send unclear/incomplete/retake_required scans to AI or emit biomarker JSON
    if is_medical and quality_decision == "accepted":
        lab_origin, biomarkers = await extract_with_ai(local_out["ai_payload"])
        local_lab = local_out.get("local_lab_origin") or {}
        for field_name in ("lab_name", "report_date", "address", "email", "contact"):
            if local_lab.get(field_name):
                setattr(lab_origin, field_name, local_lab[field_name])
        if lab_origin.report_date:
            lab_origin.test_date_iso = normalize_report_date_iso(lab_origin.report_date)
    else:
        lab_origin = LabOrigin()
        biomarkers = []
    local_out["timings_ms"]["ai_extract_ms"] = round((time.perf_counter() - t_ai) * 1000, 1)
    local_out["timings_ms"]["total_ms"] = round((time.perf_counter() - t_req_start) * 1000, 1)

    resp = ExtractResponse(
        filename=file.filename or "uploaded_report",
        report_hash=local_out["report_hash"],
        duplicate_detected=duplicate,
        file_type=local_out["file_type"],
        ocr_engine=local_out["ocr_engine"],
        is_medical_report=is_medical,
        quality_decision=quality_decision,
        retake_reason=local_out.get("retake_reason"),
        timings_ms=local_out["timings_ms"],
        warnings=local_out["warnings"],
        redaction_counts=local_out["redaction_counts"],
        ai_payload=local_out["ai_payload"],
        lab_origin=lab_origin,
        biomarkers=biomarkers,
        needs_review_count=sum(1 for b in biomarkers if b.needs_review),
        pages=local_out["pages"],
        raw_rows=local_out["raw_rows"],
    )

    if auto_save and quality_decision == "accepted":
        # Strip all raw PII (raw_rows, raw token text & preview images in prod) before persisting to MongoDB
        sanitized_snapshot = resp.model_dump()
        sanitized_snapshot["raw_rows"] = []
        if isinstance(sanitized_snapshot.get("pages"), list):
            clean_pages = []
            for pg in sanitized_snapshot["pages"]:
                pg_copy = dict(pg)
                if not settings.dev_mode:
                    pg_copy["preview_data_url"] = None
                if isinstance(pg_copy.get("tokens"), list):
                    pg_copy["tokens"] = [
                        {**t, "text": ""} for t in pg_copy["tokens"] if isinstance(t, dict)
                    ]
                clean_pages.append(pg_copy)
            sanitized_snapshot["pages"] = clean_pages

        patient_context = local_out.get("patient_context") or {"sex": None, "age_bracket": None}

        saved = repo.save(
            user_id,
            {
                "filename": resp.filename,
                "report_hash": resp.report_hash,
                "ocr_engine": resp.ocr_engine,
                "is_medical_report": resp.is_medical_report,
                "test_date": resp.lab_origin.test_date_iso,
                "lab_origin": resp.lab_origin.model_dump(),
                "biomarkers": [b.model_dump() for b in resp.biomarkers],
                "patient_context": patient_context,
                "snapshot": sanitized_snapshot,
            },
        )
        resp.saved_id = saved["id"]
        # Persist raw file bytes locally so clicking a Saved record allows instant rescanning in any method
        try:
            UPLOADS_DIR.mkdir(parents=True, exist_ok=True)
            ext = Path(resp.filename or "").suffix.lower() or f".{resp.file_type}"
            (UPLOADS_DIR / f"{saved['id']}{ext}").write_bytes(data)
        except Exception:
            pass

    return resp


@router.post("/confirm", response_model=SavedReportResponse)
async def confirm_report(
    payload: ConfirmReportRequest,
    user_id: str = Depends(get_current_user_id),
) -> SavedReportResponse:
    """Persist user-confirmed, PII-free biomarkers and lab origin to MongoDB."""
    doc = payload.model_dump()
    test_date = payload.lab_origin.test_date_iso or normalize_report_date_iso(payload.lab_origin.report_date)
    if test_date:
        doc["test_date"] = test_date
        doc["lab_origin"]["test_date_iso"] = test_date
    saved = repo.save(user_id, doc)
    return SavedReportResponse(**saved)


@router.post("/{report_id}/analyze", response_model=AnalysisResponse)
async def analyze_report(
    report_id: str,
    force_refresh: bool = False,
    user_id: str = Depends(get_current_user_id),
) -> AnalysisResponse:
    """Stage 6: Run Frontier AI educational analysis on confirmed report and cache in MongoDB."""
    rec = repo.get(user_id, report_id)
    if not rec:
        raise ReportError("report_not_found", "Report not found.", 404)

    biomarkers = [BiomarkerItem(**b) for b in rec.get("biomarkers", [])]
    lab_origin = rec.get("lab_origin") or {}

    if rec.get("analysis") and not force_refresh and isinstance(rec["analysis"], dict) and "analysis" in rec["analysis"]:
        cached_data = dict(rec["analysis"])
        cached_data.setdefault("lab_origin", lab_origin)
        cached_data.setdefault("biomarkers", [b.model_dump() for b in biomarkers])
        return AnalysisResponse(cached=True, **cached_data)

    analysis = await analyze_with_ai(
        report_id,
        biomarkers,
        rec.get("patient_context", {}),
        lab_origin=lab_origin,
    )
    repo.save_analysis(user_id, report_id, analysis)
    return AnalysisResponse(cached=False, **analysis)


def _resolve_is_medical(rec: dict[str, Any], snap: dict[str, Any]) -> bool:
    if "is_medical_report" in rec and isinstance(rec["is_medical_report"], bool):
        return rec["is_medical_report"]
    if "is_medical_report" in snap and isinstance(snap["is_medical_report"], bool):
        return snap["is_medical_report"]
    snap_rows = [row.get("text", "") for row in (snap.get("ai_payload") or {}).get("masked_rows", [])]
    return classify_medical_report(snap_rows) if snap_rows else True


@router.get("")
async def list_reports(user_id: str = Depends(get_current_user_id)) -> list[dict[str, Any]]:
    rows = repo.list_for_user(user_id)
    out = []
    for r in rows:
        snap = r.get("snapshot") or {}
        item = {k: v for k, v in r.items() if k != "snapshot"}
        item["has_snapshot"] = bool(snap)
        if not item.get("ocr_engine"):
            item["ocr_engine"] = snap.get("ocr_engine") or "azure-doc-intel"
        is_med = _resolve_is_medical(item, snap)
        item["is_medical_report"] = is_med
        if not is_med:
            item["lab_origin"] = {}
        item.pop("owner_name", None)
        out.append(item)
    return out


@router.get("/{report_id}/snapshot")
async def get_report_snapshot(report_id: str, user_id: str = Depends(get_current_user_id)) -> dict[str, Any]:
    """Return the full saved extraction snapshot so clicking a saved report reloads the entire UI."""
    rec = repo.get(user_id, report_id)
    if not rec:
        raise ReportError("report_not_found", "Report not found.", 404)
    if rec.get("snapshot"):
        snap = dict(rec["snapshot"])
        snap["saved_id"] = rec["id"]
        is_med = _resolve_is_medical(rec, snap)
        snap["is_medical_report"] = is_med
        snap.pop("ownership", None)
        if not is_med:
            snap["lab_origin"] = {}
        if isinstance(snap.get("ai_payload"), dict):
            payload = dict(snap["ai_payload"])
            payload.pop("retake_reason", None)
            payload.pop("warnings", None)
            payload["is_medical_report"] = is_med
            snap["ai_payload"] = payload
        if isinstance(rec.get("analysis"), dict) and "analysis" in rec["analysis"]:
            snap["cached_analysis"] = rec["analysis"]
        return snap
    raise ReportError("snapshot_unavailable", "No saved visual snapshot exists for this record.", 404)


def _safe_content_disposition(filename: str) -> str:
    clean = re.sub(r'[\r\n"\\]+', "_", filename).strip() or "report"
    ascii_name = clean.encode("ascii", "ignore").decode("ascii") or "report"
    return f'inline; filename="{ascii_name}"; filename*=UTF-8\'\'{quote(clean)}'


@router.get("/{report_id}/file")
async def get_report_file(report_id: str, user_id: str = Depends(get_current_user_id)) -> Response:
    """Return the original uploaded file (or preview PNG fallback) so Saved records can be re-attached and rescanned."""
    rec = repo.get(user_id, report_id)
    if not rec:
        raise ReportError("report_not_found", "Report not found.", 404)
    filename = rec.get("filename") or f"{report_id}.png"
    if UPLOADS_DIR.exists():
        for cand in UPLOADS_DIR.glob(f"{report_id}.*"):
            mime = mimetypes.guess_type(filename)[0] or "application/octet-stream"
            return Response(
                content=cand.read_bytes(),
                media_type=mime,
                headers={"Content-Disposition": _safe_content_disposition(filename)},
            )
    snap = rec.get("snapshot") or {}
    pages = snap.get("pages") or []
    if pages and pages[0].get("preview_data_url", "").startswith("data:image/png;base64,"):
        b64 = pages[0]["preview_data_url"].split(",", 1)[1]
        png_bytes = base64.b64decode(b64)
        fallback_name = Path(filename).stem + ".png"
        return Response(
            content=png_bytes,
            media_type="image/png",
            headers={"Content-Disposition": _safe_content_disposition(fallback_name)},
        )
    raise ReportError("file_unavailable", "Original file is not available for this saved record.", 404)


@router.delete("")
async def delete_all_reports(user_id: str = Depends(get_current_user_id)) -> dict[str, int]:
    ids = [r["id"] for r in repo.list_for_user(user_id)]
    count = repo.delete_all(user_id)
    if UPLOADS_DIR.exists():
        for rid in ids:
            for cand in UPLOADS_DIR.glob(f"{rid}.*"):
                cand.unlink(missing_ok=True)
    return {"deleted_count": count}


@router.delete("/{report_id}")
async def delete_report(report_id: str, user_id: str = Depends(get_current_user_id)) -> dict[str, bool]:
    if not repo.delete(user_id, report_id):
        raise ReportError("report_not_found", "Report not found.", 404)
    if UPLOADS_DIR.exists():
        for cand in UPLOADS_DIR.glob(f"{report_id}.*"):
            cand.unlink(missing_ok=True)
    return {"deleted": True}
