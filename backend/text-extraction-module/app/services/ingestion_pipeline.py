from __future__ import annotations

import uuid
from datetime import datetime, timezone
from pathlib import Path

from fastapi import HTTPException, UploadFile, status

from app.config import Settings, get_settings
from app.schemas import (
    IngestionResponse,
    PageExtraction,
    PresidioForwardStatus,
    PresidioHandoffPayload,
    SubmissionMethod,
)
from app.services.image_preprocessor import (
    ImageClarityMetrics,
    SUPPORTED_IMAGE_EXTENSIONS,
    normalize_photo_for_ocr,
)
from app.services.paddle_extractor import PaddleOcrExtractor
from app.services.pdf_extractor import PyMuPdfFullExtractor
from app.services.presidio_handoff import forward_to_presidio
from app.services.quality_gate import evaluate_extraction_quality

ALLOWED_EXTENSIONS = {".pdf"} | SUPPORTED_IMAGE_EXTENSIONS

# Simple in-memory history of ingested reports in the current session
INGESTION_HISTORY: dict[str, IngestionResponse] = {}


def _detect_extension(filename: str, content_type: str | None) -> str:
    ext = Path(filename).suffix.lower()
    if ext in ALLOWED_EXTENSIONS:
        return ext
    ct = (content_type or "").lower()
    mapping = {
        "application/pdf": ".pdf",
        "image/jpeg": ".jpg",
        "image/jpg": ".jpg",
        "image/png": ".png",
        "image/webp": ".webp",
        "image/heic": ".heic",
        "image/heif": ".heif",
        "image/bmp": ".bmp",
        "image/tiff": ".tiff",
        "image/gif": ".gif",
    }
    return mapping.get(ct, ext)


async def ingest_report_file(
    file: UploadFile,
    *,
    submission_method: SubmissionMethod = "photo_upload",
    patient_ref: str | None = None,
    settings: Settings | None = None,
) -> IngestionResponse:
    cfg = settings or get_settings()
    filename = file.filename or ("camera_capture.jpg" if submission_method == "live_camera" else "report")
    ext = _detect_extension(filename, file.content_type)

    if ext not in ALLOWED_EXTENSIONS:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=(
                f"Unsupported file format '{ext or file.content_type}'. "
                f"Supported: PDF and major image formats ({', '.join(sorted(SUPPORTED_IMAGE_EXTENSIONS))})."
            ),
        )

    raw_bytes = await file.read()
    if not raw_bytes:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Uploaded file is empty")
    if len(raw_bytes) > cfg.max_upload_mb * 1024 * 1024:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail=f"File exceeds maximum size of {cfg.max_upload_mb} MB",
        )

    report_id = f"ing_{uuid.uuid4().hex[:12]}"
    stored_path: str | None = None
    if cfg.save_uploaded_files:
        cfg.upload_dir.mkdir(parents=True, exist_ok=True)
        safe_name = Path(filename).name.replace(" ", "_")
        target = cfg.upload_dir / f"{report_id}_{safe_name}"
        target.write_bytes(raw_bytes)
        stored_path = str(target)

    paddle = PaddleOcrExtractor(lang=cfg.paddle_ocr_lang, enabled=cfg.enable_paddle_ocr)
    warnings: list[str] = []
    pages: list[PageExtraction] = []
    engine_used = "none"
    clarity_metrics: ImageClarityMetrics | None = None

    if ext == ".pdf":
        pdf_extractor = PyMuPdfFullExtractor(
            paddle_extractor=paddle,
            min_native_chars=cfg.pdf_min_native_chars_per_page,
            render_dpi=cfg.pdf_render_dpi,
            ocr_embedded_images=cfg.pdf_ocr_embedded_images,
        )
        pdf_out = pdf_extractor.extract(raw_bytes)
        pages = pdf_out.pages
        engine_used = pdf_out.engine_used
        warnings.extend(pdf_out.warnings)
    else:
        try:
            normalized = normalize_photo_for_ocr(
                raw_bytes,
                min_width_px=cfg.image_min_width_px,
                min_global_sharpness=cfg.image_min_sharpness,
                min_tile_sharpness=cfg.image_min_tile_sharpness,
            )
        except Exception as exc:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Could not decode image file ({ext}): {exc}",
            ) from exc

        clarity_metrics = normalized.clarity
        ocr_out = paddle.extract_from_png_bytes(normalized.png_bytes)
        warnings.extend(ocr_out.warnings)
        engine_used = "paddleocr"
        pages = [
            PageExtraction(
                pageNumber=1,
                source="paddleocr",
                text=ocr_out.text,
                confidence=ocr_out.confidence,
                lineCount=len(ocr_out.lines),
                lines=ocr_out.lines,
            )
        ]

    # Combine ALL pages into raw full_text
    if len(pages) == 1:
        raw_full_text = pages[0].text
    else:
        raw_full_text = "\n\n".join(
            f"--- Page {p.pageNumber} ({p.source}) ---\n{p.text}" for p in pages
        ).strip()

    # Run strict 2-outcome medical quality gate (Presidio OR Retake)
    quality = evaluate_extraction_quality(
        pages=pages,
        full_text=raw_full_text,
        clarity=clarity_metrics,
        settings=cfg,
    )
    warnings.extend(quality.reasons)

    # Safety rule: NEVER expose or forward risky partial text to Presidio if quality gate failed
    if not quality.readyForPresidio:
        safe_presidio_text = ""
        safe_pages: list[PageExtraction] = []
    else:
        safe_presidio_text = raw_full_text
        safe_pages = pages

    presidio_payload = PresidioHandoffPayload(
        reportId=report_id,
        patientRef=patient_ref,
        filename=filename,
        fileType=ext.lstrip("."),
        submissionMethod=submission_method,
        extractedAt=datetime.now(timezone.utc).isoformat(),
        pageCount=len(pages),
        engineUsed=engine_used,
        overallConfidence=quality.effectiveConfidence,
        qualityDecision=quality.decision,
        readyForPresidio=quality.readyForPresidio,
        needsRetake=not quality.readyForPresidio,
        fullText=safe_presidio_text,
        pages=safe_pages,
        warnings=warnings,
    )

    # Only forward to Presidio if the quality gate PASSED
    if quality.readyForPresidio:
        handoff_status = await forward_to_presidio(presidio_payload, settings=cfg)
    else:
        handoff_status = PresidioForwardStatus(
            forwarded=False,
            targetUrl=cfg.presidio_service_url or None,
            detail=f"Blocked from Presidio handoff (retake_required): {quality.userActionMessage}",
        )

    response = IngestionResponse(
        reportId=report_id,
        storedFilePath=stored_path,
        quality=quality,
        presidioPayload=presidio_payload,
        presidioHandoff=handoff_status,
    )
    INGESTION_HISTORY[report_id] = response
    return response
