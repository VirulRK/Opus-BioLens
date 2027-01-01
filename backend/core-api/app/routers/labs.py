"""Lab Admin Portal & Report Delivery router (Owner: REP / Vidath — 244002F).

Endpoints:
- GET   /api/v1/labs/status           -> readiness probe
- GET   /api/v1/labs/me               -> partner lab branch metadata
- PATCH /api/v1/labs/me               -> update partner lab branch details
- GET   /api/v1/labs/patients/lookup  -> look up BioLens patient profile by mobile number
- POST  /api/v1/labs/extract-preview  -> forward PDF/photo to ocr-pii-service for OCR + PII preview
- POST  /api/v1/labs/deliveries       -> save & deliver verified report to patient + log delivery
- GET   /api/v1/labs/deliveries       -> list pushed deliveries & live dashboard KPI stats
"""
from __future__ import annotations

from fastapi import APIRouter, Depends, File, Form, Header, Query, UploadFile

from app.config import Settings, get_settings
from app.errors import AdminServiceError
from app.services.lab_repository import DEFAULT_LAB_BRANCH, LabRepository, get_lab_repository
from app.services.lab_service import (
    MAX_LAB_UPLOAD_BYTES,
    LabBranchProfile,
    LabBranchUpdateRequest,
    LabDeliveriesListResponse,
    LabDeliveryCreateRequest,
    LabDeliveryRecord,
    LabExtractPreviewResponse,
    LabPatientCandidate,
    compute_dashboard_stats,
    create_lab_delivery,
    extract_report_via_ocr_service,
)

router = APIRouter(prefix="/api/v1/labs", tags=["lab_portal"])

UPLOAD_CHUNK_BYTES = 64 * 1024


def _resolve_lab_id(x_lab_id: str | None = Header(default=None)) -> str:
    """Resolve active partner lab ID (falls back to default dev branch in Sprint 1)."""
    return (x_lab_id or "").strip() or DEFAULT_LAB_BRANCH["lab_id"]


async def _read_bounded_upload(upload: UploadFile) -> bytes:
    chunks: list[bytes] = []
    total = 0
    while True:
        chunk = await upload.read(UPLOAD_CHUNK_BYTES)
        if not chunk:
            break
        total += len(chunk)
        if total > MAX_LAB_UPLOAD_BYTES:
            raise AdminServiceError("file_too_large", "Uploaded file exceeds the 10 MB limit.", 413)
        chunks.append(chunk)
    return b"".join(chunks)


@router.get("/status")
def labs_module_status() -> dict[str, str]:
    """Readiness probe confirming the lab_portal router is mounted."""
    return {"module": "lab_portal", "status": "ready"}


@router.get("/me", response_model=LabBranchProfile)
def get_lab_branch_profile(
    lab_id: str = Depends(_resolve_lab_id),
    repo: LabRepository = Depends(get_lab_repository),
) -> LabBranchProfile:
    """Return partner lab branch details for the authenticated Lab Admin."""
    return LabBranchProfile(**repo.get_lab_branch(lab_id))


@router.patch("/me", response_model=LabBranchProfile)
def update_lab_branch_profile(
    payload: LabBranchUpdateRequest,
    lab_id: str = Depends(_resolve_lab_id),
    repo: LabRepository = Depends(get_lab_repository),
) -> LabBranchProfile:
    """Update editable branch metadata (branch name, address, phone, email)."""
    updated = repo.update_lab_branch(lab_id, payload.model_dump(exclude_none=True))
    return LabBranchProfile(**updated)


@router.get("/patients/lookup", response_model=list[LabPatientCandidate])
def lookup_lab_patients(
    q: str = Query(
        default="",
        min_length=1,
        description="Patient mobile number (e.g. 0774128890 or +94774128890)",
    ),
    repo: LabRepository = Depends(get_lab_repository),
) -> list[LabPatientCandidate]:
    """Search BioLens patients by mobile number so reports deliver to the verified profile."""
    matches = repo.lookup_patient(q)
    return [LabPatientCandidate(**m) for m in matches]


@router.post("/extract-preview", response_model=LabExtractPreviewResponse)
async def extract_lab_report_preview(
    file: UploadFile = File(...),
    pdf_password: str | None = Form(default=None),
    settings: Settings = Depends(get_settings),
) -> LabExtractPreviewResponse:
    """Run OCR + Presidio PII anonymization via `ocr-pii-service` so lab staff can verify
    biomarker cards before pushing the report to the patient."""
    file_bytes = await _read_bounded_upload(file)
    return await extract_report_via_ocr_service(
        file_bytes=file_bytes,
        filename=file.filename or "lab_report.pdf",
        content_type=file.content_type or "application/octet-stream",
        pdf_password=pdf_password,
        settings=settings,
    )


@router.post("/deliveries", response_model=LabDeliveryRecord)
def push_lab_delivery(
    payload: LabDeliveryCreateRequest,
    lab_id: str = Depends(_resolve_lab_id),
    repo: LabRepository = Depends(get_lab_repository),
) -> LabDeliveryRecord:
    """Persist a verified lab report directly to the patient's profile and log delivery history."""
    return create_lab_delivery(payload, lab_id=lab_id, repo=repo)


@router.get("/deliveries", response_model=LabDeliveriesListResponse)
def list_lab_deliveries(
    status: str | None = Query(
        default=None,
        description="all | delivered | retake_required | failed",
    ),
    search: str | None = Query(default=None),
    lab_id: str = Depends(_resolve_lab_id),
    repo: LabRepository = Depends(get_lab_repository),
) -> LabDeliveriesListResponse:
    """Return dashboard KPI stats and filtered delivery history for the partner lab."""
    all_items = repo.list_deliveries(lab_id)
    filtered = repo.list_deliveries(lab_id, status=status, search=search)
    return LabDeliveriesListResponse(
        stats=compute_dashboard_stats(all_items),
        deliveries=[LabDeliveryRecord(**d) for d in filtered],
    )
