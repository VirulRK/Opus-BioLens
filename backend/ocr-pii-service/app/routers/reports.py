"""REST API routes for report ingestion, Azure Blob storage, catalog normalization,
MongoDB dual-collection sync, longitudinal trends, and Frontier AI analysis."""
from __future__ import annotations

import asyncio
import base64
import logging
import mimetypes
import re
import time
from datetime import datetime
from pathlib import Path
from typing import Any
from urllib.parse import quote

from fastapi import APIRouter, Depends, File, Form, Query, UploadFile
from fastapi.responses import Response

from app.auth import get_current_user_id
from app.config import settings
from app.db import ReportRepository, get_repo
from app.errors import ReportError
from app.pipeline.ingest import render_document_previews
from app.pipeline.orchestrator import classify_medical_report, run_local_pipeline
from app.schemas import (
    AnalysisResponse,
    BiomarkerItem,
    BiomarkerTrendResponse,
    ConfirmReportRequest,
    ExtractResponse,
    SavedReportResponse,
    TrendPoint,
    UpdateReportRequest,
)
from app.services.ai_service import analyze_with_ai, extract_with_ai, normalize_report_date_iso
from app.services.blob_storage import BlobStorageService, get_blob_storage
from app.services.catalog import derive_report_title, normalize_biomarkers

logger = logging.getLogger(__name__)

UPLOAD_CHUNK_BYTES = 64 * 1024  # 64 KB chunks to prevent OOM DoS on oversized uploads

router = APIRouter(prefix="/reports", tags=["reports"])


async def _read_upload_bounded(upload: UploadFile, max_bytes: int) -> bytes:
    """Stream an UploadFile in chunks and abort immediately if it exceeds max_bytes."""
    chunks: list[bytes] = []
    total = 0
    while True:
        chunk = await upload.read(UPLOAD_CHUNK_BYTES)
        if not chunk:
            break
        total += len(chunk)
        if total > max_bytes:
            logger.warning(
                "Rejected oversized upload '%s' (> %d bytes).",
                upload.filename or "unknown",
                max_bytes,
            )
            raise ReportError(
                "file_too_large",
                f"Uploaded file exceeds the {settings.max_file_mb} MB limit.",
                413,
            )
        chunks.append(chunk)
    return b"".join(chunks)


def _format_short_date_label(iso_date: str) -> str:
    """Format 'YYYY-MM-DD' into a compact chart axis label like '14 Oct'."""
    try:
        dt = datetime.strptime(iso_date[:10], "%Y-%m-%d")
        return dt.strftime("%d %b").lstrip("0")
    except ValueError:
        return iso_date[:10]


@router.post("/preview")
async def preview_report(
    file: UploadFile = File(...),
    pdf_password: str | None = Form(default=None),
    user_id: str = Depends(get_current_user_id),
) -> dict[str, Any]:
    """Fast pre-scan visual preview for any uploaded PDF or image (including HEIC/TIFF/BMP)."""
    _ = user_id
    data = await _read_upload_bounded(file, settings.max_file_bytes)
    file_type, pages_out = await asyncio.to_thread(render_document_previews, data, pdf_password)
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
    profile_id: str | None = Form(default=None),
    source: str = Form(default="Manual Upload"),
    title: str | None = Form(default=None),
    include_previews: bool = Form(default=False),
    include_dev_details: bool = Form(default=False),
    auto_save: bool = Form(default=False),
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
    storage: BlobStorageService = Depends(get_blob_storage),
) -> ExtractResponse:
    """Ingest PDF/photo, run strict quality gate + local Presidio PII firewall,
    extract structured biomarkers via AI, and normalize against `biomarker_catalog`."""
    t_req_start = time.perf_counter()
    data = await _read_upload_bounded(file, settings.max_file_bytes)
    allow_previews = include_previews and settings.dev_mode
    allow_dev_details = (include_dev_details or include_previews) and settings.dev_mode

    local_out = await run_local_pipeline(
        data=data,
        pdf_password=pdf_password,
        include_previews=allow_previews,
        include_dev_details=allow_dev_details,
    )

    is_medical = bool(local_out.get("is_medical_report", True))
    quality_decision = local_out.get("quality_decision", "accepted")

    existing_dup = repository.get_by_hash(user_id, local_out["report_hash"], profile_id=profile_id)
    duplicate = existing_dup is not None
    if duplicate and "duplicate_report" not in local_out["warnings"]:
        local_out["warnings"].append("duplicate_report")

    t_ai = time.perf_counter()
    # Hard safety gate: NEVER send unclear/retake_required or non-medical scans to AI
    if is_medical and quality_decision == "accepted":
        test_date, raw_biomarkers = await extract_with_ai(local_out["ai_payload"])
        catalog = repository.get_catalog()
        biomarkers = normalize_biomarkers(raw_biomarkers, catalog=catalog)
    else:
        test_date = None
        biomarkers = []
    local_out["timings_ms"]["ai_extract_ms"] = round((time.perf_counter() - t_ai) * 1000, 1)
    local_out["timings_ms"]["total_ms"] = round((time.perf_counter() - t_req_start) * 1000, 1)

    masked_texts = [row.text for row in local_out["ai_payload"].masked_rows]
    derived_title = (title or "").strip() or derive_report_title(
        biomarkers,
        masked_rows=masked_texts,
        fallback_filename=file.filename,
    )

    resp = ExtractResponse(
        filename=file.filename or "uploaded_report",
        title=derived_title,
        report_hash=local_out["report_hash"],
        duplicate_detected=duplicate,
        file_type=local_out["file_type"],
        ocr_engine=local_out["ocr_engine"],
        is_medical_report=is_medical,
        quality_decision=quality_decision,
        retake_reason=local_out.get("retake_reason"),
        timings_ms=local_out["timings_ms"],
        warnings=local_out["warnings"],
        ai_payload=local_out["ai_payload"],
        test_date=test_date,
        biomarkers=biomarkers,
        needs_review_count=sum(1 for b in biomarkers if b.needs_review),
        pages=local_out["pages"],
        raw_rows=local_out["raw_rows"],
    )

    if duplicate and existing_dup:
        resp.saved_id = existing_dup.get("id")
    elif auto_save and is_medical and quality_decision == "accepted":
        sanitized_snapshot = resp.model_dump()
        sanitized_snapshot["raw_rows"] = []
        if isinstance(sanitized_snapshot.get("pages"), list):
            clean_pages = []
            for pg in sanitized_snapshot["pages"]:
                pg_copy = dict(pg)
                pg_copy["preview_data_url"] = None
                if isinstance(pg_copy.get("tokens"), list):
                    pg_copy["tokens"] = [
                        {**t, "text": ""} for t in pg_copy["tokens"] if isinstance(t, dict)
                    ]
                clean_pages.append(pg_copy)
            sanitized_snapshot["pages"] = clean_pages

        patient_context = local_out.get("patient_context") or {"sex": None, "age_bracket": None}
        saved = repository.save(
            user_id,
            {
                "profile_id": profile_id or user_id,
                "title": derived_title,
                "source": source,
                "filename": resp.filename,
                "report_hash": resp.report_hash,
                "ocr_engine": resp.ocr_engine,
                "is_medical_report": resp.is_medical_report,
                "test_date": resp.test_date,
                "biomarkers": [b.model_dump() for b in resp.biomarkers],
                "patient_context": patient_context,
                "snapshot": sanitized_snapshot,
            },
        )
        resp.saved_id = saved["id"]

        try:
            blob_meta = await asyncio.to_thread(
                storage.upload_file,
                user_id,
                saved["id"],
                resp.filename,
                resp.file_type,
                data,
            )
            repository.update(user_id, saved["id"], {"original_file": blob_meta})
        except Exception as exc:
            logger.warning("Failed storing original file for report %s: %s", saved["id"], exc)

    return resp


@router.post("/confirm", response_model=SavedReportResponse)
async def confirm_report(
    payload: ConfirmReportRequest,
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
) -> SavedReportResponse:
    """Normalize and persist user-confirmed, PII-free biomarkers to `reports` + `biomarker_observations`."""
    catalog = repository.get_catalog()
    normalized = [
        b.model_copy(update={"user_confirmed": True})
        for b in normalize_biomarkers(payload.biomarkers, catalog=catalog)
    ]
    doc = payload.model_dump()
    doc["biomarkers"] = [b.model_dump() for b in normalized]
    doc["profile_id"] = payload.profile_id or user_id
    doc["title"] = (payload.title or "").strip() or derive_report_title(normalized)
    if payload.test_date:
        doc["test_date"] = normalize_report_date_iso(payload.test_date) or payload.test_date
    saved = repository.save(user_id, doc)
    return SavedReportResponse(**saved)


@router.get("/catalog")
async def list_biomarker_catalog(
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
) -> list[dict[str, Any]]:
    """Return canonical Sri Lankan biomarker definitions from `biomarker_catalog`."""
    _ = user_id
    return repository.get_catalog()


@router.get("/biomarkers")
async def list_tracked_biomarkers(
    profile_id: str | None = Query(default=None),
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
) -> list[dict[str, Any]]:
    """List distinct biomarkers recorded for a profile with latest value and reading count."""
    return repository.list_tracked_biomarkers(user_id, profile_id=profile_id)


@router.get("/trends/{canonical_key}", response_model=BiomarkerTrendResponse)
async def get_biomarker_trend(
    canonical_key: str,
    profile_id: str | None = Query(default=None),
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
) -> BiomarkerTrendResponse:
    """Return chronologically ordered cross-lab trend data for a canonical biomarker."""
    pid = profile_id or user_id
    obs = repository.get_biomarker_trend(user_id, canonical_key, profile_id=pid)
    cat_entry = next(
        (c for c in repository.get_catalog() if c.get("canonical_key") == canonical_key),
        None,
    )

    points = [
        TrendPoint(
            observation_id=str(o.get("id") or ""),
            report_id=str(o.get("report_id") or ""),
            test_date=str(o.get("test_date") or ""),
            label=_format_short_date_label(str(o.get("test_date") or "")),
            value=float(o["canonical_value"]),
            unit=o.get("canonical_unit"),
            ref_min=o.get("ref_min"),
            ref_max=o.get("ref_max"),
            lab_name=o.get("lab_name"),
            status=str(o.get("status") or "unknown"),  # type: ignore[arg-type]
        )
        for o in obs
    ]

    has_min = len(points) >= 2
    direction: str = "insufficient_data"
    net_change_pct: float | None = None
    if has_min:
        first_v = points[0].value
        last_v = points[-1].value
        net_change_pct = round(((last_v - first_v) / abs(first_v)) * 100.0, 1) if first_v != 0 else 0.0
        if abs(net_change_pct) < 2.0:
            direction = "stable"
        elif net_change_pct > 0:
            direction = "increasing"
        else:
            direction = "decreasing"

    latest = obs[-1] if obs else {}
    return BiomarkerTrendResponse(
        profile_id=pid,
        canonical_key=canonical_key,
        display_name=latest.get("display_name") or (cat_entry or {}).get("display_name") or canonical_key,
        loinc_code=latest.get("loinc_code") or (cat_entry or {}).get("loinc_code"),
        category=latest.get("category") or (cat_entry or {}).get("category"),
        unit=latest.get("canonical_unit") or (cat_entry or {}).get("canonical_unit"),
        ref_min=latest.get("ref_min") if latest.get("ref_min") is not None else (cat_entry or {}).get("default_ref_min"),
        ref_max=latest.get("ref_max") if latest.get("ref_max") is not None else (cat_entry or {}).get("default_ref_max"),
        reference_range=latest.get("reference_range"),
        has_minimum_data_points=has_min,
        direction=direction,  # type: ignore[arg-type]
        net_change_pct=net_change_pct,
        points=points,
    )


@router.post("/{report_id}/analyze", response_model=AnalysisResponse)
async def analyze_report(
    report_id: str,
    force_refresh: bool = False,
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
) -> AnalysisResponse:
    """Run Frontier AI educational analysis on a confirmed report and cache in MongoDB."""
    rec = repository.get(user_id, report_id)
    if not rec:
        raise ReportError("report_not_found", "Report not found.", 404)

    biomarkers = [BiomarkerItem(**b) for b in rec.get("biomarkers", [])]
    test_date = rec.get("test_date")

    if (
        rec.get("analysis")
        and not force_refresh
        and isinstance(rec["analysis"], dict)
        and "analysis" in rec["analysis"]
    ):
        cached_data = dict(rec["analysis"])
        cached_data.pop("lab_origin", None)
        cached_data.setdefault("test_date", test_date)
        cached_data.setdefault("biomarkers", [b.model_dump() for b in biomarkers])
        return AnalysisResponse(cached=True, **cached_data)

    analysis = await analyze_with_ai(
        report_id,
        biomarkers,
        rec.get("patient_context", {}),
        test_date=test_date,
    )
    repository.save_analysis(user_id, report_id, analysis)
    return AnalysisResponse(cached=False, **analysis)


def _resolve_is_medical(rec: dict[str, Any], snap: dict[str, Any]) -> bool:
    if "is_medical_report" in rec and isinstance(rec["is_medical_report"], bool):
        return rec["is_medical_report"]
    if "is_medical_report" in snap and isinstance(snap["is_medical_report"], bool):
        return snap["is_medical_report"]
    snap_rows = [row.get("text", "") for row in (snap.get("ai_payload") or {}).get("masked_rows", [])]
    return classify_medical_report(snap_rows) if snap_rows else True


@router.get("")
async def list_reports(
    profile_id: str | None = Query(default=None),
    search: str | None = Query(default=None),
    filter_by: str | None = Query(default=None, description="all | needs_attention | lab_delivered | ai_analyzed"),
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
) -> list[dict[str, Any]]:
    """List saved reports for a user/profile with optional search and quick filter."""
    rows = repository.list_for_user(
        user_id,
        profile_id=profile_id,
        search=search,
        filter_by=filter_by,
    )
    out = []
    for r in rows:
        snap = r.get("snapshot") or {}
        item = {k: v for k, v in r.items() if k not in {"snapshot", "lab_origin"}}
        item["has_snapshot"] = bool(snap)
        if not item.get("ocr_engine"):
            item["ocr_engine"] = snap.get("ocr_engine") or "azure-doc-intel"
        item["is_medical_report"] = _resolve_is_medical(item, snap)
        out.append(item)
    return out


@router.get("/{report_id}")
async def get_report(
    report_id: str,
    profile_id: str | None = Query(default=None),
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
) -> dict[str, Any]:
    """Return a single saved report (without heavy snapshot) for Report Detail view."""
    rec = repository.get(user_id, report_id, profile_id=profile_id)
    if not rec:
        raise ReportError("report_not_found", "Report not found.", 404)
    return {k: v for k, v in rec.items() if k != "snapshot"}


@router.patch("/{report_id}")
async def update_report(
    report_id: str,
    payload: UpdateReportRequest,
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
) -> dict[str, Any]:
    """Update report title, date, or edited biomarkers and re-sync `biomarker_observations`."""
    updates: dict[str, Any] = {}
    if payload.title is not None:
        updates["title"] = payload.title.strip()
    if payload.test_date is not None:
        updates["test_date"] = normalize_report_date_iso(payload.test_date) or payload.test_date
    if payload.biomarkers is not None:
        catalog = repository.get_catalog()
        norm_bios = [
            b.model_copy(update={"user_confirmed": True})
            for b in normalize_biomarkers(payload.biomarkers, catalog=catalog)
        ]
        updates["biomarkers"] = [b.model_dump() for b in norm_bios]

    updated = repository.update(user_id, report_id, updates)
    if not updated:
        raise ReportError("report_not_found", "Report not found.", 404)
    return {k: v for k, v in updated.items() if k != "snapshot"}


@router.get("/{report_id}/snapshot")
async def get_report_snapshot(
    report_id: str,
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
    storage: BlobStorageService = Depends(get_blob_storage),
) -> dict[str, Any]:
    """Return the saved extraction snapshot, lazily rendering page previews in DEV_MODE."""
    rec = repository.get(user_id, report_id)
    if not rec:
        raise ReportError("report_not_found", "Report not found.", 404)
    if not rec.get("snapshot"):
        raise ReportError("snapshot_unavailable", "No saved visual snapshot exists for this record.", 404)

    snap = dict(rec["snapshot"])
    snap.pop("ownership", None)
    snap.pop("lab_origin", None)
    snap.pop("redaction_counts", None)
    snap["saved_id"] = rec["id"]
    is_med = _resolve_is_medical(rec, snap)
    snap["is_medical_report"] = is_med
    if isinstance(snap.get("ai_payload"), dict):
        payload = dict(snap["ai_payload"])
        for extra_key in (
            "retake_reason",
            "warnings",
            "redaction_counts",
            "is_medical_report",
            "has_unreadable_regions",
            "unreadable_region_count",
        ):
            payload.pop(extra_key, None)
        snap["ai_payload"] = payload

    if isinstance(rec.get("analysis"), dict) and "analysis" in rec["analysis"]:
        snap["cached_analysis"] = rec["analysis"]

    pages = snap.get("pages")
    if settings.dev_mode and isinstance(pages, list) and pages and not pages[0].get("preview_data_url"):
        blob_name = (rec.get("original_file") or {}).get("blob_name")
        try:
            raw_bytes = await asyncio.to_thread(storage.download_file, report_id, blob_name)
            if raw_bytes:
                _, rendered = await asyncio.to_thread(render_document_previews, raw_bytes, None)
                by_num = {p["page"]: p["preview_data_url"] for p in rendered}
                snap["pages"] = [
                    {**pg, "preview_data_url": by_num.get(pg.get("page"))}
                    for pg in pages
                    if isinstance(pg, dict)
                ]
        except Exception as exc:
            logger.warning("Lazy preview rendering failed for report %s: %s", report_id, exc)

    return snap


def _safe_content_disposition(filename: str) -> str:
    clean = re.sub(r'[\r\n"\\]+', "_", filename).strip() or "report"
    ascii_name = clean.encode("ascii", "ignore").decode("ascii") or "report"
    return f'inline; filename="{ascii_name}"; filename*=UTF-8\'\'{quote(clean)}'


@router.get("/{report_id}/file")
async def get_report_file(
    report_id: str,
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
    storage: BlobStorageService = Depends(get_blob_storage),
) -> Response:
    """Stream the original uploaded file from Azure Blob Storage (or preview PNG fallback)."""
    rec = repository.get(user_id, report_id)
    if not rec:
        raise ReportError("report_not_found", "Report not found.", 404)
    filename = rec.get("filename") or f"{report_id}.png"
    blob_name = (rec.get("original_file") or {}).get("blob_name")

    raw_bytes = await asyncio.to_thread(storage.download_file, report_id, blob_name)
    if raw_bytes is not None:
        mime = mimetypes.guess_type(filename)[0] or "application/octet-stream"
        return Response(
            content=raw_bytes,
            media_type=mime,
            headers={"Content-Disposition": _safe_content_disposition(filename)},
        )

    snap = rec.get("snapshot") or {}
    pages = snap.get("pages") or []
    if pages and (pages[0].get("preview_data_url") or "").startswith("data:image/png;base64,"):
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
async def delete_all_reports(
    profile_id: str | None = Query(default=None),
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
    storage: BlobStorageService = Depends(get_blob_storage),
) -> dict[str, int]:
    """Soft-delete all reports for a user/profile, cascade observations, and clean up stored blobs."""
    existing = repository.list_for_user(user_id, profile_id=profile_id)
    count = repository.delete_all(user_id, profile_id=profile_id)
    for rec in existing:
        blob_name = (rec.get("original_file") or {}).get("blob_name")
        await asyncio.to_thread(storage.delete_file, rec["id"], blob_name)
    return {"deleted_count": count}


@router.delete("/{report_id}")
async def delete_report(
    report_id: str,
    user_id: str = Depends(get_current_user_id),
    repository: ReportRepository = Depends(get_repo),
    storage: BlobStorageService = Depends(get_blob_storage),
) -> dict[str, bool]:
    """Soft-delete a single report, cascade-delete its trend observations, and remove stored blob."""
    rec = repository.get(user_id, report_id)
    if not rec or not repository.delete(user_id, report_id):
        raise ReportError("report_not_found", "Report not found.", 404)
    blob_name = (rec.get("original_file") or {}).get("blob_name")
    await asyncio.to_thread(storage.delete_file, report_id, blob_name)
    return {"deleted": True}
