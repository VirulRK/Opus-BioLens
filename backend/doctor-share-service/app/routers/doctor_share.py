"""Patient-facing Doctor Share pass management and notification routes."""
from __future__ import annotations

from datetime import timedelta
from uuid import uuid4

from fastapi import APIRouter, Depends, Query, Request, status
from pymongo import DESCENDING

from app.auth import authorize_profile_access, get_current_user_id, get_header_profile_id, resolve_profile_id
from app.config import settings
from app.constants import (
    COL_GRANTS,
    COL_NOTIFICATIONS,
    COL_REPORTS,
    HOURS_PER_UNIT,
    NOTIFICATION_LIST_LIMIT,
    NOTIFICATION_TYPE_DOCTOR_QR,
    SHARE_PATH_PREFIX,
    SHORT_PATH_PREFIX,
    ActorRole,
    AuditAction,
    ErrorCode,
    ExtensionAction,
    ExtensionStatus,
    RevokedBy,
)
from app.db import db, format_utc, parse_utc, utc_now, utc_now_iso
from app.errors import ServiceError
from app.schemas import (
    CreatePassRequest,
    CreatePassResponse,
    ExtensionRespondRequest,
    NotificationReadResponse,
    NotificationsListResponse,
    PassesListResponse,
    PassResponse,
    ReactivatePassRequest,
    ReportsListResponse,
    UpdatePassRequest,
)
from app.services.audit_service import (
    clear_grant_notification_highlights,
    ensure_highlighted_extension_notification,
    write_audit_log,
)
from app.services.blob_service import blob_service
from app.services.grant_service import (
    cap_expiry_to_max,
    get_grant_or_404,
    resolve_report_title,
    serialize_pass,
    serialize_report_summary,
    validate_owned_reports,
)
from app.services.token_service import (
    compute_expires_at,
    generate_access_code,
    generate_share_token,
    hash_secret,
    normalize_access_code,
)

router = APIRouter(prefix="/doctor-share", tags=["Doctor Share"])


@router.get("/reports", response_model=ReportsListResponse)
def list_shareable_reports(
    profile_id: str | None = Query(default=None),
    user_id: str = Depends(get_current_user_id),
    header_profile_id: str | None = Depends(get_header_profile_id),
) -> dict:
    """List non-deleted reports for a profile that the caller can share."""
    target_profile_id = resolve_profile_id(profile_id, header_profile_id)
    authorize_profile_access(db, user_id, target_profile_id, require_privileged=True)

    now = utc_now()
    docs = list(
        db.col(COL_REPORTS)
        .find({"profile_id": target_profile_id, "deleted_at": None})
        .sort("test_date", DESCENDING)
    )
    return {
        "profile_id": target_profile_id,
        "reports": [serialize_report_summary(doc, blob_service, now=now) for doc in docs],
    }


@router.post("/passes", response_model=CreatePassResponse, status_code=status.HTTP_201_CREATED)
def create_share_pass(
    body: CreatePassRequest,
    request: Request,
    user_id: str = Depends(get_current_user_id),
) -> dict:
    """Create a temporary doctor share pass. Plaintext token and code are returned only once."""
    authorize_profile_access(db, user_id, body.profile_id, require_privileged=True)
    report_docs = validate_owned_reports(db, body.profile_id, body.shared_report_ids)

    now = utc_now()
    now_iso = format_utc(now)
    expires_at = compute_expires_at(now, body.duration_config)

    raw_token = generate_share_token()
    raw_access_code = generate_access_code()
    token_hash = hash_secret(raw_token)
    access_code_hash = hash_secret(normalize_access_code(raw_access_code))

    grant_id = f"grant_{uuid4().hex[:12]}"
    grant_doc = {
        "_id": grant_id,
        "profile_id": body.profile_id,
        "created_by_user_id": user_id,
        "session_name": body.session_name.strip() if body.session_name else None,
        "shared_report_ids": list(body.shared_report_ids),
        "report_titles": [resolve_report_title(doc) for doc in report_docs],
        "duration_config": body.duration_config.model_dump(mode="json"),
        "access_token_hash": token_hash,
        "access_code_hash": access_code_hash,
        "created_at": now_iso,
        "updated_at": now_iso,
        "expires_at": format_utc(expires_at),
        "is_revoked": False,
        "revoked_at": None,
        "revoked_by": None,
        "extension_request": None,
    }
    db.col(COL_GRANTS).insert_one(grant_doc)

    write_audit_log(
        db,
        action=AuditAction.PASS_CREATED,
        profile_id=body.profile_id,
        grant_id=grant_id,
        actor_role=ActorRole.PATIENT,
        request=request,
        actor_user_id=user_id,
        details={"reports_count": len(body.shared_report_ids), "expires_at": grant_doc["expires_at"]},
    )

    return {
        "grant": serialize_pass(grant_doc, now=now),
        "token": raw_token,
        "share_url": f"{settings.portal_base_url}{SHARE_PATH_PREFIX}{raw_token}",
        "short_url": f"{settings.portal_base_url}{SHORT_PATH_PREFIX}{raw_token}",
        "access_code": raw_access_code,
    }


@router.get("/passes", response_model=PassesListResponse)
def list_share_passes(
    profile_id: str | None = Query(default=None),
    user_id: str = Depends(get_current_user_id),
    header_profile_id: str | None = Depends(get_header_profile_id),
) -> dict:
    """List doctor share passes for a profile, newest first."""
    target_profile_id = resolve_profile_id(profile_id, header_profile_id)
    authorize_profile_access(db, user_id, target_profile_id, require_privileged=True)

    now = utc_now()
    docs = list(db.col(COL_GRANTS).find({"profile_id": target_profile_id}).sort("created_at", DESCENDING))
    return {
        "profile_id": target_profile_id,
        "passes": [serialize_pass(doc, now=now) for doc in docs],
    }


@router.patch("/passes/{grant_id}", response_model=PassResponse)
def update_share_pass(
    grant_id: str,
    body: UpdatePassRequest,
    request: Request,
    user_id: str = Depends(get_current_user_id),
) -> dict:
    """Update a pass name, shared reports, or duration (recalculates expires_at from now)."""
    grant = get_grant_or_404(db, grant_id)
    authorize_profile_access(db, user_id, str(grant["profile_id"]), require_privileged=True)

    now = utc_now()
    updates: dict = {"updated_at": format_utc(now)}

    if body.session_name is not None:
        updates["session_name"] = body.session_name.strip() or None

    if body.shared_report_ids is not None:
        report_docs = validate_owned_reports(db, str(grant["profile_id"]), body.shared_report_ids)
        updates["shared_report_ids"] = list(body.shared_report_ids)
        updates["report_titles"] = [resolve_report_title(doc) for doc in report_docs]

    if body.duration_config is not None:
        new_expiry = compute_expires_at(now, body.duration_config)
        updates["duration_config"] = body.duration_config.model_dump(mode="json")
        updates["expires_at"] = format_utc(new_expiry)

    db.col(COL_GRANTS).update_one({"_id": grant_id}, {"$set": updates})
    updated = get_grant_or_404(db, grant_id)

    write_audit_log(
        db,
        action=AuditAction.PASS_UPDATED,
        profile_id=str(grant["profile_id"]),
        grant_id=grant_id,
        actor_role=ActorRole.PATIENT,
        request=request,
        actor_user_id=user_id,
        details={"updated_fields": sorted(k for k in updates if k != "updated_at")},
    )
    return {"grant": serialize_pass(updated, now=now)}


@router.post("/passes/{grant_id}/revoke", response_model=PassResponse)
def revoke_share_pass(
    grant_id: str,
    request: Request,
    user_id: str = Depends(get_current_user_id),
) -> dict:
    """Immediately revoke a doctor share pass."""
    grant = get_grant_or_404(db, grant_id)
    authorize_profile_access(db, user_id, str(grant["profile_id"]), require_privileged=True)

    now = utc_now()
    now_iso = format_utc(now)
    db.col(COL_GRANTS).update_one(
        {"_id": grant_id},
        {
            "$set": {
                "is_revoked": True,
                "revoked_at": now_iso,
                "revoked_by": RevokedBy.PATIENT.value,
                "updated_at": now_iso,
            }
        },
    )
    clear_grant_notification_highlights(db, grant_id)
    updated = get_grant_or_404(db, grant_id)

    write_audit_log(
        db,
        action=AuditAction.PASS_REVOKED,
        profile_id=str(grant["profile_id"]),
        grant_id=grant_id,
        actor_role=ActorRole.PATIENT,
        request=request,
        actor_user_id=user_id,
        details={"revoked_by": RevokedBy.PATIENT.value},
    )
    return {"grant": serialize_pass(updated, now=now)}


@router.post("/passes/{grant_id}/reactivate", response_model=PassResponse)
def reactivate_share_pass(
    grant_id: str,
    body: ReactivatePassRequest,
    request: Request,
    user_id: str = Depends(get_current_user_id),
) -> dict:
    """Reactivate a revoked or expired pass with a fresh duration from now."""
    grant = get_grant_or_404(db, grant_id)
    authorize_profile_access(db, user_id, str(grant["profile_id"]), require_privileged=True)

    now = utc_now()
    now_iso = format_utc(now)
    new_expiry = compute_expires_at(now, body.duration_config)
    db.col(COL_GRANTS).update_one(
        {"_id": grant_id},
        {
            "$set": {
                "is_revoked": False,
                "revoked_at": None,
                "revoked_by": None,
                "duration_config": body.duration_config.model_dump(mode="json"),
                "expires_at": format_utc(new_expiry),
                "updated_at": now_iso,
            }
        },
    )
    updated = get_grant_or_404(db, grant_id)

    write_audit_log(
        db,
        action=AuditAction.PASS_REACTIVATED,
        profile_id=str(grant["profile_id"]),
        grant_id=grant_id,
        actor_role=ActorRole.PATIENT,
        request=request,
        actor_user_id=user_id,
        details={"expires_at": updated["expires_at"]},
    )
    return {"grant": serialize_pass(updated, now=now)}


@router.post("/passes/{grant_id}/extension/respond", response_model=PassResponse)
def respond_to_extension(
    grant_id: str,
    body: ExtensionRespondRequest,
    request: Request,
    user_id: str = Depends(get_current_user_id),
) -> dict:
    """Approve, ignore, or decline a doctor's extension request."""
    grant = get_grant_or_404(db, grant_id)
    profile_id = str(grant["profile_id"])
    authorize_profile_access(db, user_id, profile_id, require_privileged=True)

    ext_req = grant.get("extension_request")
    if not isinstance(ext_req, dict):
        raise ServiceError(ErrorCode.EXTENSION_NOT_FOUND, "No extension request exists for this pass.", 404)

    now = utc_now()
    now_iso = format_utc(now)
    updated_ext = dict(ext_req)
    updated_ext["responded_at"] = now_iso
    updates: dict = {"updated_at": now_iso}

    if body.action == ExtensionAction.APPROVE:
        if body.duration_config is not None:
            candidate_expiry = compute_expires_at(now, body.duration_config)
            updates["duration_config"] = body.duration_config.model_dump(mode="json")
        else:
            req_hours = int(ext_req["requested_duration_value"]) * HOURS_PER_UNIT[ext_req["requested_duration_unit"]]
            base_dt = max(now, parse_utc(grant["expires_at"]))
            candidate_expiry = base_dt + timedelta(hours=req_hours)
        updates["expires_at"] = format_utc(cap_expiry_to_max(candidate_expiry, now))
        updated_ext["status"] = ExtensionStatus.APPROVED.value
        updates["extension_request"] = updated_ext
        db.col(COL_GRANTS).update_one({"_id": grant_id}, {"$set": updates})
        clear_grant_notification_highlights(db, grant_id)
        audit_action = AuditAction.EXTENSION_APPROVED

    elif body.action == ExtensionAction.IGNORE:
        updated_ext["status"] = ExtensionStatus.IGNORED.value
        updates["extension_request"] = updated_ext
        db.col(COL_GRANTS).update_one({"_id": grant_id}, {"$set": updates})
        session_label = grant.get("session_name") or "Doctor Share Pass"
        ensure_highlighted_extension_notification(
            db,
            grant=grant,
            title=f"Pending extension request: {session_label}",
            message="You ignored a doctor's extension request. Review and approve or decline it when ready.",
        )
        audit_action = AuditAction.EXTENSION_IGNORED

    else:
        updated_ext["status"] = ExtensionStatus.DECLINED.value
        updates["extension_request"] = updated_ext
        db.col(COL_GRANTS).update_one({"_id": grant_id}, {"$set": updates})
        clear_grant_notification_highlights(db, grant_id)
        audit_action = AuditAction.EXTENSION_DECLINED

    updated = get_grant_or_404(db, grant_id)
    write_audit_log(
        db,
        action=audit_action,
        profile_id=profile_id,
        grant_id=grant_id,
        actor_role=ActorRole.PATIENT,
        request=request,
        actor_user_id=user_id,
        details={"action": body.action.value, "expires_at": updated["expires_at"]},
    )
    return {"grant": serialize_pass(updated, now=now)}


@router.get("/notifications", response_model=NotificationsListResponse)
def list_notifications(user_id: str = Depends(get_current_user_id)) -> dict:
    """List doctorQr notifications for the authenticated user."""
    docs = list(
        db.col(COL_NOTIFICATIONS)
        .find({"recipient_user_id": user_id, "type": NOTIFICATION_TYPE_DOCTOR_QR})
        .sort("created_at", DESCENDING)
        .limit(NOTIFICATION_LIST_LIMIT)
    )
    return {
        "notifications": [
            {
                "id": str(doc["_id"]),
                "recipient_user_id": str(doc["recipient_user_id"]),
                "profile_id": doc.get("profile_id"),
                "grant_id": doc.get("grant_id"),
                "type": doc["type"],
                "action_type": doc.get("action_type"),
                "title": doc.get("title", ""),
                "message": doc.get("message", ""),
                "is_read": bool(doc.get("is_read", False)),
                "is_highlighted": bool(doc.get("is_highlighted", False)),
                "requires_action": bool(doc.get("requires_action", False)),
                "created_at": doc["created_at"],
            }
            for doc in docs
        ]
    }


@router.patch("/notifications/{notification_id}/read", response_model=NotificationReadResponse)
def mark_notification_read(
    notification_id: str,
    user_id: str = Depends(get_current_user_id),
) -> dict:
    """Mark a notification belonging to the current user as read."""
    result = db.col(COL_NOTIFICATIONS).update_one(
        {"_id": notification_id, "recipient_user_id": user_id},
        {"$set": {"is_read": True, "read_at": utc_now_iso()}},
    )
    if result.matched_count == 0:
        raise ServiceError(ErrorCode.NOTIFICATION_NOT_FOUND, "Notification not found.", 404)
    return {"updated": True}
