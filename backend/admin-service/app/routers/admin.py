"""Thin HTTP router layer for BioLens System Admin REST endpoints.

Delegates all business logic, guardrails, and database interactions to AdminService.
"""

from __future__ import annotations

from typing import Any

from fastapi import APIRouter, Depends, Query, Request
from fastapi.responses import StreamingResponse

from app.auth import require_system_admin
from app.constants import DEFAULT_AUDIT_LIMIT, MAX_AUDIT_LIMIT
from app.schemas import (
    AdminLoginRequest,
    AdminLoginResponse,
    BiomarkerDeleteRequest,
    BiomarkerUpsertRequest,
    BroadcastRequest,
    BroadcastResponse,
    LabAdminAssignRequest,
    LabCreateRequest,
    LabStatusUpdateRequest,
    OverviewResponse,
    PlatformConfigRequest,
    RevokeGrantRequest,
    RevokeGrantResponse,
    SynonymAddRequest,
    TicketReplyRequest,
    UserRoleUpdateRequest,
    UserStatusUpdateRequest,
)
from app.services.admin_service import AdminService, get_admin_service

router = APIRouter(prefix="/api/v1/admin", tags=["system_admin"])


def _client_ip(request: Request) -> str:
    """Extract the client IP address from an incoming FastAPI request."""
    return request.client.host if request.client else "unknown"


@router.post("/auth/login", response_model=AdminLoginResponse)
def admin_login(
    body: AdminLoginRequest,
    request: Request,
    service: AdminService = Depends(get_admin_service),
) -> AdminLoginResponse:
    """Authenticate an active system_admin account and return a Bearer JWT."""
    return service.authenticate_admin(body, _client_ip(request))


@router.get("/overview", response_model=OverviewResponse)
def get_overview(
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> OverviewResponse:
    """Return high-level governance metrics across platform collections."""
    return service.get_overview(admin)


# --- Partner Labs ---
@router.get("/labs")
def list_labs(
    status_filter: str | None = Query(default=None, alias="status"),
    _admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> list[dict[str, Any]]:
    """List partner laboratories with optional status filtering."""
    return service.list_labs(status_filter)


@router.post("/labs")
def create_lab(
    body: LabCreateRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Register a new partner diagnostic laboratory."""
    return service.register_lab(body, admin, _client_ip(request))


@router.patch("/labs/{lab_id}/status")
def update_lab_status(
    lab_id: str,
    body: LabStatusUpdateRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Approve, suspend, or move a laboratory back to pending review."""
    return service.update_lab_status(lab_id, body, admin, _client_ip(request))


@router.post("/labs/{lab_id}/admins")
def assign_lab_admin(
    lab_id: str,
    body: LabAdminAssignRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Assign an existing user account as Lab Admin for a partner laboratory."""
    return service.assign_lab_admin(lab_id, body.user_id, admin, _client_ip(request))


@router.delete("/labs/{lab_id}/admins/{user_id}")
def revoke_lab_admin(
    lab_id: str,
    user_id: str,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Unlink a Lab Admin user from a partner laboratory."""
    return service.revoke_lab_admin(lab_id, user_id, admin, _client_ip(request))


@router.get("/labs/{lab_id}/deliveries")
def list_lab_deliveries(
    lab_id: str,
    _admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> list[dict[str, Any]]:
    """List recent report deliveries pushed by a specific partner lab."""
    return service.list_lab_deliveries(lab_id)


# --- User & Role Governance ---
@router.get("/users")
def list_users(
    role: str | None = None,
    status_filter: str | None = Query(default=None, alias="status"),
    _admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> list[dict[str, Any]]:
    """List user metadata records (excluding password hashes and medical data)."""
    return service.list_users(role, status_filter)


@router.patch("/users/{user_id}/status")
def update_user_status(
    user_id: str,
    body: UserStatusUpdateRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Enable or disable a user account with self-lockout and last-admin protection."""
    return service.update_user_status(user_id, body, admin, _client_ip(request))


@router.patch("/users/{user_id}/role")
def update_user_role(
    user_id: str,
    body: UserRoleUpdateRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Change a user's RBAC role and synchronize partner lab assignments."""
    return service.update_user_role(user_id, body, admin, _client_ip(request))


@router.post("/users/{user_id}/unlock")
def unlock_user(
    user_id: str,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Unlock a locked user account and reset its failed login attempt counter."""
    return service.unlock_user(user_id, admin, _client_ip(request))


# --- Biomarker Clinical Dictionary ---
@router.get("/biomarker-catalog")
def list_biomarkers(
    _admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> list[dict[str, Any]]:
    """List canonical biomarker clinical dictionary entries."""
    return service.list_biomarkers()


@router.post("/biomarker-catalog")
def create_biomarker(
    body: BiomarkerUpsertRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Create a new biomarker catalog entry."""
    return service.upsert_biomarker(body.canonical_key, body, admin, _client_ip(request))


@router.put("/biomarker-catalog/{canonical_key}")
def upsert_biomarker(
    canonical_key: str,
    body: BiomarkerUpsertRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Create or update a canonical biomarker catalog entry."""
    return service.upsert_biomarker(canonical_key, body, admin, _client_ip(request))


@router.post("/biomarker-catalog/{canonical_key}/synonyms")
def add_biomarker_synonym(
    canonical_key: str,
    body: SynonymAddRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Add an OCR synonym to an existing canonical biomarker."""
    return service.add_biomarker_synonym(canonical_key, body.synonym, admin, _client_ip(request))


@router.delete("/biomarker-catalog/{canonical_key}")
def delete_biomarker(
    canonical_key: str,
    body: BiomarkerDeleteRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, bool]:
    """Delete a biomarker catalog entry with a mandatory audit reason."""
    return service.delete_biomarker(canonical_key, body.reason, admin, _client_ip(request))


# --- Customer Support Desk ---
@router.get("/support-tickets")
def list_tickets(
    _admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> list[dict[str, Any]]:
    """List submitted customer support tickets."""
    return service.list_tickets()


@router.post("/support-tickets/{ticket_id}/reply")
def reply_ticket(
    ticket_id: str,
    body: TicketReplyRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Reply to a support ticket, optionally resolve it, and notify the user."""
    return service.reply_ticket(ticket_id, body, admin, _client_ip(request))


# --- Audit Logs & Doctor Share Oversight ---
@router.get("/audit-logs")
def list_audit_logs(
    category: str | None = None,
    limit: int = Query(default=DEFAULT_AUDIT_LIMIT, ge=1, le=MAX_AUDIT_LIMIT),
    _admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> list[dict[str, Any]]:
    """List immutable security and governance audit log entries."""
    return service.list_audit_logs(category, limit)


@router.get("/audit-logs/export.csv")
def export_audit_logs_csv(
    category: str | None = None,
    _admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> StreamingResponse:
    """Export audit log entries as a formula-safe CSV file."""
    csv_text = service.export_audit_logs_csv(category)
    return StreamingResponse(
        iter([csv_text]),
        media_type="text/csv",
        headers={"Content-Disposition": "attachment; filename=biolens_audit_logs.csv"},
    )


@router.get("/doctor-grants")
def list_doctor_grants(
    _admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> list[dict[str, Any]]:
    """List Doctor Share access grants without exposing raw OTP hashes."""
    return service.list_doctor_grants()


@router.post("/doctor-grants/{grant_id}/revoke", response_model=RevokeGrantResponse)
def emergency_revoke_grant(
    grant_id: str,
    body: RevokeGrantRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> RevokeGrantResponse:
    """Emergency-revoke an active Doctor Share pass."""
    return service.emergency_revoke_grant(grant_id, body, admin, _client_ip(request))


# --- Broadcasts & Platform Configuration ---
@router.post("/broadcasts", response_model=BroadcastResponse)
def send_broadcast(
    body: BroadcastRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> BroadcastResponse:
    """Send an in-app broadcast announcement to active users."""
    return service.dispatch_broadcast(body, admin, _client_ip(request))


@router.put("/config")
def save_platform_config(
    body: PlatformConfigRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
    service: AdminService = Depends(get_admin_service),
) -> dict[str, Any]:
    """Update platform-wide operational configuration settings."""
    return service.save_platform_config(body, admin, _client_ip(request))
