from __future__ import annotations

from typing import Optional

from fastapi import APIRouter, File, Form, HTTPException, UploadFile, status

from app.schemas import IngestionResponse, SubmissionMethod
from app.services.ingestion_pipeline import INGESTION_HISTORY, ingest_report_file

router = APIRouter(prefix="/api/v1/ingest", tags=["Report Ingestion (Vidath)"])


@router.post("/report", response_model=IngestionResponse)
async def ingest_report(
    file: UploadFile = File(..., description="PDF or photo (JPG, PNG, WEBP, HEIC, BMP, TIFF, GIF)"),
    submissionMethod: SubmissionMethod = Form("photo_upload"),
    patientRef: Optional[str] = Form(default=None),
) -> IngestionResponse:
    """Ingests a PDF, uploaded photo, or live camera capture, extracts 100% of text
    via PyMuPDF / PaddleOCR, and returns the standardized JSON payload for Presidio.
    """
    return await ingest_report_file(
        file=file,
        submission_method=submissionMethod,
        patient_ref=patientRef,
    )


@router.get("/reports", response_model=list[IngestionResponse])
async def list_ingested_reports() -> list[IngestionResponse]:
    return list(reversed(list(INGESTION_HISTORY.values())))


@router.get("/reports/{report_id}", response_model=IngestionResponse)
async def get_ingested_report(report_id: str) -> IngestionResponse:
    item = INGESTION_HISTORY.get(report_id)
    if not item:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Ingested report not found")
    return item


@router.delete("/reports/{report_id}")
async def delete_ingested_report(report_id: str) -> dict[str, str]:
    if report_id not in INGESTION_HISTORY:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Ingested report not found")
    del INGESTION_HISTORY[report_id]
    return {"status": "deleted", "reportId": report_id}
