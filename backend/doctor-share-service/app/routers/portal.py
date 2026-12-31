"""Doctor-facing portal routes enforcing grace window, OTP lock, RBAC, and Rule 3 projection."""
from __future__ import annotations

from datetime import timedelta
from urllib.parse import quote

from fastapi import APIRouter, Header, Query, Request
from fastapi.responses import Response

from app.auth import decode_portal_session_token, require_portal_session
from app.constants import (
    CACHE_CONTROL_NO_STORE,
    COL_GRANTS,
    COL_REPORTS,
    OTP_GRACE_MINUTES,
    REPORT_PORTAL_PROJECTION,
    ActorRole,
    AuditAction,
    ErrorCode,
    ExtensionStatus,
    FileDisposition,
    NotificationActionType,
    PortalSessionStatus,
    RevokedBy,
)
from app.db import db, format_utc, parse_utc, utc_now
from app.errors import ServiceError
from app.schemas import (
    PortalAccessRequest,
    PortalAccessResponse,
    PortalExtensionRequest,
    PortalExtensionResponse,
    PortalRemoveResponse,
    PortalSyncRequest,
    PortalSyncResponse,
    PortalUnlockRequest,
)
from app.services.audit_service import (
    clear_grant_notification_highlights,
    create_doctor_qr_notification,
    extract_client_meta,
    resolve_notification_recipients,
    write_audit_log,
)
from app.services.blob_service import blob_service
from app.services.grant_service import (
    build_portal_bundle,
    compute_portal_status,
    get_grant_or_404,
    resolve_patient_summary,
)
from app.services.token_service import (
    create_device_session_token,
    hash_secret,
    is_within_grace_window,
    normalize_access_code,
    rate_limiter,
    verify_secret,
)

router = APIRouter(prefix="/portal", tags=["Doctor Portal"])


def _raise_if_revoked_or_expired(grant: dict, now) -> None:
    if grant.get("is_revoked"):
        reason = (
            "removed_by_doctor"
            if grant.get("revoked_by") == RevokedBy.DOCTOR.value
            else "revoked_by_patient"
        )
        raise ServiceError(
            ErrorCode.GRANT_REVOKED,
            "This share pass is no longer active.",
            410,
            details={"reason": reason},
        )
    if now > parse_utc(grant["expires_at"]):
        raise ServiceError(
            ErrorCode.GRANT_EXPIRED,
            "This share pass has expired.",
            410,
        )


def _check_rate_limit_or_raise(grant: dict, *, rate_key: str, request: Request, now) -> str:
    ip_address, _ = extract_client_meta(request)
    try:
        rate_limiter.check_allowed(rate_key, ip_address, now=now)
    except ServiceError:
        write_audit_log(
            db,
            action=AuditAction.PORTAL_RATE_LIMITED,
            profile_id=str(grant["profile_id"]),
            grant_id=str(grant["_id"]),
            actor_role=ActorRole.DOCTOR,
            request=request,
        )
        raise
    return ip_address


def _verify_access_code_or_raise(
    grant: dict,
    *,
    raw_code: str,
    rate_key: str,
    request: Request,
    now,
) -> None:
    grant_id = str(grant["_id"])
    profile_id = str(grant["profile_id"])
    ip_address = _check_rate_limit_or_raise(grant, rate_key=rate_key, request=request, now=now)

    normalized = normalize_access_code(raw_code)
    if not normalized or not verify_secret(normalized, str(grant["otp_hash"])):
        remaining = rate_limiter.record_failure(rate_key, ip_address, now=now)
        write_audit_log(
            db,
            action=AuditAction.PORTAL_ACCESS_CODE_FAILED,
            profile_id=profile_id,
            grant_id=grant_id,
            actor_role=ActorRole.DOCTOR,
            request=request,
            details={"remaining_attempts": remaining},
        )
        raise ServiceError(
            ErrorCode.INVALID_ACCESS_CODE,
            "Invalid access code.",
            401,
            details={"remaining_attempts": remaining},
        )

    rate_limiter.clear(rate_key, ip_address)


@router.post("/access", response_model=PortalAccessResponse)
def access_portal_pass(body: PortalAccessRequest, request: Request) -> dict:
    """Exchange a share URL token (plus optional access code after the 10-min grace window) for a session."""
    token_hash = hash_secret(body.token.strip())
    grant = db.col(COL_GRANTS).find_one({"access_token_hash": token_hash})
    if not grant:
        raise ServiceError(ErrorCode.GRANT_NOT_FOUND, "Share link not found.", 404)

    now = utc_now()
    _raise_if_revoked_or_expired(grant, now)

    grant_id = str(grant["_id"])
    profile_id = str(grant["profile_id"])
    within_grace = is_within_grace_window(grant["created_at"], now=now)

    if not within_grace:
        _check_rate_limit_or_raise(grant, rate_key=grant_id, request=request, now=now)
        if not body.access_code or not body.access_code.strip():
            patient = resolve_patient_summary(db, profile_id, now=now)
            write_audit_log(
                db,
                action=AuditAction.PORTAL_ACCESS_CODE_REQUIRED,
                profile_id=profile_id,
                grant_id=grant_id,
                actor_role=ActorRole.DOCTOR,
                request=request,
            )
            raise ServiceError(
                ErrorCode.ACCESS_CODE_REQUIRED,
                "Access code required after the 10-minute grace window.",
                403,
                details={
                    "session_name": grant.get("session_name"),
                    "patient_name": patient["full_name"],
                },
            )
        _verify_access_code_or_raise(grant, raw_code=body.access_code, rate_key=grant_id, request=request, now=now)

    session_token = create_device_session_token(grant_id, profile_id, unlocked_at=now)
    grace_until = parse_utc(grant["created_at"]) + timedelta(minutes=OTP_GRACE_MINUTES)
    unlocked_until = max(grace_until, now + timedelta(minutes=OTP_GRACE_MINUTES))

    write_audit_log(
        db,
        action=AuditAction.PORTAL_ACCESS_GRANTED,
        profile_id=profile_id,
        grant_id=grant_id,
        actor_role=ActorRole.DOCTOR,
        request=request,
        details={"grace_window_bypass": within_grace},
    )

    bundle = build_portal_bundle(
        db,
        blob_service,
        grant,
        status=PortalSessionStatus.ACTIVE,
        unlocked_until=unlocked_until,
        now=now,
    )
    return {"device_session_token": session_token, "bundle": bundle}


@router.post("/sessions/sync", response_model=PortalSyncResponse)
def sync_portal_sessions(body: PortalSyncRequest) -> dict:
    """Refresh status and clinical bundles for cached doctor sessions (reports=[] if not active)."""
    now = utc_now()
    bundles: list[dict] = []

    for item in body.sessions:
        try:
            claims = decode_portal_session_token(item.device_session_token, expected_grant_id=item.grant_id)
        except ServiceError:
            continue

        grant = db.col(COL_GRANTS).find_one({"_id": item.grant_id})
        if not grant:
            continue

        session_status, unlocked_until = compute_portal_status(
            grant,
            unlocked_at=claims.get("unlocked_at"),
            now=now,
        )
        bundles.append(
            build_portal_bundle(
                db,
                blob_service,
                grant,
                status=session_status,
                unlocked_until=unlocked_until,
                now=now,
            )
        )

    return {"bundles": bundles}


@router.post("/sessions/{grant_id}/unlock", response_model=PortalAccessResponse)
def unlock_portal_session(
    grant_id: str,
    body: PortalUnlockRequest,
    request: Request,
    authorization: str | None = Header(default=None),
) -> dict:
    """Verify the access code to refresh unlocked_at for another 10-minute window."""
    require_portal_session(grant_id, authorization)
    grant = get_grant_or_404(db, grant_id)

    now = utc_now()
    _raise_if_revoked_or_expired(grant, now)
    _verify_access_code_or_raise(grant, raw_code=body.access_code, rate_key=grant_id, request=request, now=now)

    profile_id = str(grant["profile_id"])
    new_token = create_device_session_token(grant_id, profile_id, unlocked_at=now)
    grace_until = parse_utc(grant["created_at"]) + timedelta(minutes=OTP_GRACE_MINUTES)
    unlocked_until = max(grace_until, now + timedelta(minutes=OTP_GRACE_MINUTES))

    write_audit_log(
        db,
        action=AuditAction.SESSION_UNLOCKED,
        profile_id=profile_id,
        grant_id=grant_id,
        actor_role=ActorRole.DOCTOR,
        request=request,
    )
    bundle = build_portal_bundle(
        db,
        blob_service,
        grant,
        status=PortalSessionStatus.ACTIVE,
        unlocked_until=unlocked_until,
        now=now,
    )
    return {"device_session_token": new_token, "bundle": bundle}


@router.get("/sessions/{grant_id}/reports/{report_id}/file")
def stream_report_file(
    grant_id: str,
    report_id: str,
    request: Request,
    disposition: FileDisposition = Query(default=FileDisposition.INLINE),
    authorization: str | None = Header(default=None),
) -> Response:
    """Stream an original report file with Cache-Control: no-store and audit logging."""
    claims = require_portal_session(grant_id, authorization)
    grant = get_grant_or_404(db, grant_id)

    now = utc_now()
    _raise_if_revoked_or_expired(grant, now)

    session_status, _ = compute_portal_status(grant, unlocked_at=claims.get("unlocked_at"), now=now)
    if session_status != PortalSessionStatus.ACTIVE:
        raise ServiceError(
            ErrorCode.SESSION_LOCKED,
            "Session is locked. Enter the access code to view or download files.",
            403,
        )

    if report_id not in grant.get("shared_report_ids", []):
        raise ServiceError(ErrorCode.FORBIDDEN, "Report is not part of this share pass.", 403)

    profile_id = str(grant["profile_id"])
    report = db.col(COL_REPORTS).find_one(
        {"_id": report_id, "profile_id": profile_id, "deleted_at": None},
        REPORT_PORTAL_PROJECTION,
    )
    if not report:
        raise ServiceError(ErrorCode.REPORT_NOT_FOUND, "Report not found.", 404)

    file_bytes, file_name, content_type = blob_service.read_original_file(report, now=now)
    audit_action = (
        AuditAction.PDF_DOWNLOADED if disposition == FileDisposition.ATTACHMENT else AuditAction.PDF_VIEWED
    )
    write_audit_log(
        db,
        action=audit_action,
        profile_id=profile_id,
        grant_id=grant_id,
        actor_role=ActorRole.DOCTOR,
        request=request,
        report_id=report_id,
        details={"disposition": disposition.value, "file_name": file_name, "size_bytes": len(file_bytes)},
    )

    safe_name = file_name.replace('"', "").replace("\r", "").replace("\n", "")
    headers = {
        "Cache-Control": CACHE_CONTROL_NO_STORE,
        "Content-Disposition": f"{disposition.value}; filename=\"{safe_name}\"; filename*=UTF-8''{quote(safe_name)}",
        "X-Content-Type-Options": "nosniff",
    }
    return Response(content=file_bytes, media_type=content_type, headers=headers)


@router.post("/sessions/{grant_id}/request-extension", response_model=PortalExtensionResponse)
def request_pass_extension(
    grant_id: str,
    body: PortalExtensionRequest,
    request: Request,
    authorization: str | None = Header(default=None),
) -> dict:
    """Allow a doctor to request a pass extension on active, locked, or expired passes."""
    require_portal_session(grant_id, authorization)
    grant = get_grant_or_404(db, grant_id)

    if grant.get("is_revoked"):
        raise ServiceError(
            ErrorCode.GRANT_REVOKED,
            "Cannot request an extension for a revoked share pass.",
            410,
            details={
                "reason": (
                    "removed_by_doctor"
                    if grant.get("revoked_by") == RevokedBy.DOCTOR.value
                    else "revoked_by_patient"
                )
            },
        )

    now = utc_now()
    now_iso = format_utc(now)
    extension_request = {
        "status": ExtensionStatus.PENDING.value,
        "requested_duration_value": body.duration_value,
        "requested_duration_unit": body.duration_unit.value,
        "note": body.note.strip() if body.note else None,
        "requested_at": now_iso,
        "responded_at": None,
    }
    db.col(COL_GRANTS).update_one(
        {"_id": grant_id},
        {"$set": {"extension_request": extension_request, "updated_at": now_iso}},
    )

    profile_id = str(grant["profile_id"])
    session_label = grant.get("session_name") or "Doctor Share Pass"
    for recipient_id in resolve_notification_recipients(db, profile_id, grant):
        create_doctor_qr_notification(
            db,
            recipient_user_id=recipient_id,
            profile_id=profile_id,
            grant_id=grant_id,
            action_type=NotificationActionType.EXTENSION_REQUESTED,
            title=f"Extension requested: {session_label}",
            message=f"Doctor requested +{body.duration_value} {body.duration_unit.value} access.",
            is_highlighted=True,
            requires_action=True,
        )

    write_audit_log(
        db,
        action=AuditAction.EXTENSION_REQUESTED,
        profile_id=profile_id,
        grant_id=grant_id,
        actor_role=ActorRole.DOCTOR,
        request=request,
        details={
            "duration_value": body.duration_value,
            "duration_unit": body.duration_unit.value,
        },
    )
    return {"grant_id": grant_id, "extension_request": extension_request}


@router.post("/sessions/{grant_id}/remove", response_model=PortalRemoveResponse)
def remove_portal_session(
    grant_id: str,
    request: Request,
    authorization: str | None = Header(default=None),
) -> dict:
    """Allow a doctor to end and remove a shared pass from their portal."""
    require_portal_session(grant_id, authorization)
    grant = get_grant_or_404(db, grant_id)

    if grant.get("is_revoked"):
        reason = (
            "removed_by_doctor"
            if grant.get("revoked_by") == RevokedBy.DOCTOR.value
            else "revoked_by_patient"
        )
        raise ServiceError(
            ErrorCode.GRANT_REVOKED,
            "This share pass is no longer active.",
            410,
            details={"reason": reason},
        )

    now = utc_now()
    now_iso = format_utc(now)
    db.col(COL_GRANTS).update_one(
        {"_id": grant_id},
        {
            "$set": {
                "is_revoked": True,
                "revoked_at": now_iso,
                "revoked_by": RevokedBy.DOCTOR.value,
                "updated_at": now_iso,
            }
        },
    )
    clear_grant_notification_highlights(db, grant_id)

    profile_id = str(grant["profile_id"])
    session_label = grant.get("session_name") or "Doctor Share Pass"
    for recipient_id in resolve_notification_recipients(db, profile_id, grant):
        create_doctor_qr_notification(
            db,
            recipient_user_id=recipient_id,
            profile_id=profile_id,
            grant_id=grant_id,
            action_type=NotificationActionType.PASS_REMOVED_BY_DOCTOR,
            title=f"Pass ended by doctor: {session_label}",
            message="The doctor ended and removed this share pass from their portal.",
            is_highlighted=False,
            requires_action=False,
        )

    write_audit_log(
        db,
        action=AuditAction.SESSION_REMOVED_BY_DOCTOR,
        profile_id=profile_id,
        grant_id=grant_id,
        actor_role=ActorRole.DOCTOR,
        request=request,
    )
    return {
        "grant_id": grant_id,
        "status": PortalSessionStatus.REMOVED_BY_DOCTOR.value,
        "revoked_at": now_iso,
    }
