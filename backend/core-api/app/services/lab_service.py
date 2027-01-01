"""Business logic, schemas, and OCR-PII ingestion orchestration for Lab Admin Portal."""
from __future__ import annotations

import logging
import re
from datetime import datetime, timezone
from typing import Any, Literal

import httpx
from pydantic import BaseModel, Field

from app.config import Settings
from app.errors import AdminServiceError
from app.services.lab_repository import LabRepository

logger = logging.getLogger(__name__)

MAX_LAB_UPLOAD_BYTES = 10 * 1024 * 1024  # 10 MB


class LabBiomarkerPayload(BaseModel):
    canonical_key: str | None = None
    loinc_code: str | None = None
    name: str = Field(..., min_length=1, max_length=120)
    value_raw: str = Field(default="")
    value_numeric: float | None = None
    canonical_value: float | None = None
    unit: str | None = None
    canonical_unit: str | None = None
    ref_min: float | None = None
    ref_max: float | None = None
    reference_range: str | None = None
    status: Literal["normal", "high", "low", "abnormal", "unknown"] = "unknown"
    is_high: bool = False
    is_low: bool = False


class LabDeliveryCreateRequest(BaseModel):
    target_user_id: str = Field(..., min_length=1)
    target_profile_id: str = Field(..., min_length=1)
    patient_mobile: str = Field(..., min_length=9, max_length=24)
    patient_name: str | None = Field(default=None, max_length=120)
    report_title: str = Field(..., min_length=2, max_length=160)
    test_date: str = Field(..., min_length=4, max_length=32)
    filename: str = Field(default="lab_report.pdf", max_length=200)
    report_hash: str = Field(default="", max_length=128)
    status: Literal["delivered", "retake_required", "failed"] = "delivered"
    biomarkers: list[LabBiomarkerPayload] = Field(default_factory=list)
    notes: str | None = Field(default=None, max_length=400)


class LabDeliveryRecord(BaseModel):
    id: str
    lab_id: str
    lab_name: str
    report_id: str | None = None
    target_user_id: str
    target_profile_id: str
    patient_mobile: str
    patient_name: str | None = None
    report_title: str
    test_date: str
    filename: str
    report_hash: str
    status: Literal["delivered", "retake_required", "failed"]
    biomarker_count: int
    abnormal_count: int
    biomarkers: list[LabBiomarkerPayload] = Field(default_factory=list)
    notes: str | None = None
    delivered_at: str


class LabDashboardStats(BaseModel):
    delivered_today: int
    total_verified: int
    needs_retake_or_failed: int
    success_rate_pct: float


class LabDeliveriesListResponse(BaseModel):
    stats: LabDashboardStats
    deliveries: list[LabDeliveryRecord]


class LabBranchProfile(BaseModel):
    lab_id: str
    lab_name: str
    branch_name: str
    accreditation_no: str
    address: str
    phone: str
    email: str
    verification_status: str = "verified"


class LabBranchUpdateRequest(BaseModel):
    branch_name: str | None = Field(default=None, min_length=2, max_length=160)
    address: str | None = Field(default=None, min_length=4, max_length=240)
    phone: str | None = Field(default=None, min_length=7, max_length=40)
    email: str | None = Field(default=None, min_length=5, max_length=120)


class LabPatientCandidate(BaseModel):
    user_id: str
    profile_id: str
    mobile_number: str
    full_name: str
    display_label: str


class LabExtractPreviewResponse(BaseModel):
    filename: str
    report_hash: str
    title: str
    test_date: str | None = None
    is_medical_report: bool
    quality_decision: Literal["accepted", "retake_required"]
    retake_reason: str | None = None
    ocr_engine: str
    biomarkers: list[LabBiomarkerPayload] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)


def compute_dashboard_stats(deliveries: list[dict[str, Any]]) -> LabDashboardStats:
    """Compute live KPI counts for the Lab Admin tracking dashboard."""
    today_iso = datetime.now(timezone.utc).date().isoformat()
    delivered = [d for d in deliveries if d.get("status") == "delivered"]
    failed_or_retake = [
        d for d in deliveries if d.get("status") in {"retake_required", "failed"}
    ]
    delivered_today = sum(
        1 for d in delivered if str(d.get("delivered_at") or "").startswith(today_iso)
    )
    total = len(deliveries)
    rate = round((len(delivered) / total) * 100.0, 1) if total > 0 else 100.0
    return LabDashboardStats(
        delivered_today=delivered_today,
        total_verified=len(delivered),
        needs_retake_or_failed=len(failed_or_retake),
        success_rate_pct=rate,
    )


async def extract_report_via_ocr_service(
    *,
    file_bytes: bytes,
    filename: str,
    content_type: str,
    pdf_password: str | None,
    settings: Settings,
) -> LabExtractPreviewResponse:
    """Forward a lab PDF/photo to `ocr-pii-service` (`/reports/extract`) for OCR + PII masking."""
    if not file_bytes:
        raise AdminServiceError("empty_file", "Uploaded report file is empty.", 400)
    if len(file_bytes) > MAX_LAB_UPLOAD_BYTES:
        raise AdminServiceError("file_too_large", "Uploaded file exceeds the 10 MB limit.", 413)

    url = f"{settings.ocr_pii_service_url}/reports/extract"
    form_data: dict[str, str] = {"auto_save": "false", "source": "Lab Delivered"}
    if pdf_password:
        form_data["pdf_password"] = pdf_password

    try:
        async with httpx.AsyncClient(timeout=90.0) as client:
            resp = await client.post(
                url,
                files={"file": (filename, file_bytes, content_type or "application/octet-stream")},
                data=form_data,
            )
    except httpx.HTTPError as exc:
        logger.error("Failed reaching ocr-pii-service at %s: %s", url, exc)
        raise AdminServiceError(
            "ocr_service_unavailable",
            "Could not reach the OCR + PII extraction service. Ensure ocr-pii-service is running.",
            503,
        ) from exc

    if resp.status_code >= 400:
        try:
            err_body = resp.json()
            code = str(err_body.get("error") or "ocr_extraction_failed")
            msg = str(err_body.get("message") or err_body.get("detail") or "OCR extraction failed.")
        except Exception:
            code = "ocr_extraction_failed"
            msg = f"OCR service returned HTTP {resp.status_code}."
        raise AdminServiceError(code, msg, resp.status_code)

    data = resp.json()
    raw_bios = data.get("biomarkers") or []
    biomarkers = [LabBiomarkerPayload(**b) for b in raw_bios]
    return LabExtractPreviewResponse(
        filename=str(data.get("filename") or filename),
        report_hash=str(data.get("report_hash") or ""),
        title=str(data.get("title") or "Verified Laboratory Report"),
        test_date=data.get("test_date"),
        is_medical_report=bool(data.get("is_medical_report", True)),
        quality_decision=data.get("quality_decision", "accepted"),
        retake_reason=data.get("retake_reason"),
        ocr_engine=str(data.get("ocr_engine") or "azure-doc-intel"),
        biomarkers=biomarkers,
        warnings=list(data.get("warnings") or []),
    )


def create_lab_delivery(
    payload: LabDeliveryCreateRequest,
    lab_id: str,
    repo: LabRepository,
) -> LabDeliveryRecord:
    """Validate and persist a lab report delivery to MongoDB (or dev memory)."""
    mobile_digits = re.sub(r"\D+", "", payload.patient_mobile)
    if len(mobile_digits) < 9 or len(mobile_digits) > 15:
        raise AdminServiceError(
            "invalid_mobile_number",
            "Please enter a valid patient mobile number (e.g., 077 412 8890 or +94 77 412 8890).",
            422,
        )

    if payload.status == "delivered" and not payload.biomarkers:
        raise AdminServiceError(
            "missing_biomarkers",
            "At least one extracted biomarker is required before delivering a verified report.",
            422,
        )

    branch = repo.get_lab_branch(lab_id)
    normalized_bios: list[dict[str, Any]] = []
    for b in payload.biomarkers:
        val = b.canonical_value if b.canonical_value is not None else b.value_numeric
        status = b.status
        if status == "unknown" and val is not None:
            if b.ref_min is not None and val < b.ref_min:
                status = "low"
            elif b.ref_max is not None and val > b.ref_max:
                status = "high"
            elif b.ref_min is not None or b.ref_max is not None:
                status = "normal"
        normalized_bios.append(
            b.model_copy(
                update={
                    "status": status,
                    "is_high": status == "high",
                    "is_low": status == "low",
                }
            ).model_dump()
        )

    saved = repo.create_delivery(
        lab_branch=branch,
        target_user_id=payload.target_user_id.strip(),
        target_profile_id=payload.target_profile_id.strip(),
        patient_mobile=payload.patient_mobile.strip(),
        patient_name=payload.patient_name.strip() if payload.patient_name else None,
        report_title=payload.report_title.strip(),
        test_date=payload.test_date.strip(),
        filename=payload.filename.strip(),
        report_hash=payload.report_hash.strip(),
        status=payload.status,
        biomarkers=normalized_bios,
        notes=payload.notes.strip() if payload.notes else None,
    )
    return LabDeliveryRecord(**saved)
