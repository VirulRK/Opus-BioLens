"""Write-only DOCTOR_ACCESS audit logging and doctorQr notification helpers."""
from __future__ import annotations

from typing import Any
from uuid import uuid4

from fastapi import Request

from app.constants import (
    COL_AUDIT_LOGS,
    COL_NOTIFICATIONS,
    COL_PROFILES,
    DEFAULT_CLIENT_IP,
    DEFAULT_USER_AGENT,
    EVENT_CATEGORY_DOCTOR_ACCESS,
    NOTIFICATION_TYPE_DOCTOR_QR,
    ActorRole,
    AuditAction,
    NotificationActionType,
)
from app.db import DatabaseManager, utc_now_iso


def extract_client_meta(request: Request) -> tuple[str, str]:
    """Extract client IP address and User-Agent header from an incoming FastAPI request."""
    forwarded_for = request.headers.get("x-forwarded-for")
    if forwarded_for:
        ip_address = forwarded_for.split(",", 1)[0].strip() or DEFAULT_CLIENT_IP
    elif request.client and request.client.host:
        ip_address = request.client.host
    else:
        ip_address = DEFAULT_CLIENT_IP
    user_agent = request.headers.get("user-agent", DEFAULT_USER_AGENT)
    return ip_address, user_agent


def write_audit_log(
    db: DatabaseManager,
    *,
    action: AuditAction,
    profile_id: str,
    grant_id: str | None,
    actor_role: ActorRole,
    request: Request | None = None,
    actor_user_id: str | None = None,
    report_id: str | None = None,
    details: dict[str, Any] | None = None,
) -> dict[str, Any]:
    """Insert an immutable audit record under event_category='DOCTOR_ACCESS'."""
    ip_address, user_agent = extract_client_meta(request) if request else (DEFAULT_CLIENT_IP, DEFAULT_USER_AGENT)
    doc: dict[str, Any] = {
        "_id": f"audit_{uuid4().hex[:12]}",
        "event_category": EVENT_CATEGORY_DOCTOR_ACCESS,
        "action_type": action.value,
        "profile_id": profile_id,
        "grant_id": grant_id,
        "report_id": report_id,
        "actor_user_id": actor_user_id,
        "actor_metadata": {
            "ip_address": ip_address,
            "user_agent": user_agent,
            "actor_role": actor_role.value,
        },
        "details": details or {},
        "timestamp": utc_now_iso(),
    }
    db.col(COL_AUDIT_LOGS).insert_one(doc)
    return doc


def resolve_notification_recipients(db: DatabaseManager, profile_id: str, grant: dict[str, Any]) -> list[str]:
    """Return unique recipient user IDs (pass creator and profile owner)."""
    recipients: list[str] = []
    creator_id = grant.get("created_by_user_id")
    if creator_id:
        recipients.append(str(creator_id))
    profile = db.col(COL_PROFILES).find_one({"_id": profile_id}, {"user_id": 1, "owner_user_id": 1})
    if profile:
        owner_id = profile.get("user_id") or profile.get("owner_user_id")
        if owner_id and str(owner_id) not in recipients:
            recipients.append(str(owner_id))
    return recipients


def create_doctor_qr_notification(
    db: DatabaseManager,
    *,
    recipient_user_id: str,
    profile_id: str,
    grant_id: str,
    action_type: NotificationActionType,
    title: str,
    message: str,
    is_highlighted: bool = False,
    requires_action: bool = False,
) -> dict[str, Any]:
    """Insert an unread doctorQr notification."""
    doc = {
        "_id": f"notif_{uuid4().hex[:12]}",
        "recipient_user_id": recipient_user_id,
        "user_id": recipient_user_id,
        "profile_id": profile_id,
        "grant_id": grant_id,
        "type": NOTIFICATION_TYPE_DOCTOR_QR,
        "action_type": action_type.value,
        "title": title,
        "message": message,
        "is_read": False,
        "is_highlighted": is_highlighted,
        "requires_action": requires_action,
        "created_at": utc_now_iso(),
    }
    db.col(COL_NOTIFICATIONS).insert_one(doc)
    return doc


def clear_grant_notification_highlights(db: DatabaseManager, grant_id: str) -> None:
    """Clear actionable highlights on doctorQr notifications for a resolved grant extension."""
    db.col(COL_NOTIFICATIONS).update_many(
        {"grant_id": grant_id, "type": NOTIFICATION_TYPE_DOCTOR_QR, "is_highlighted": True},
        {"$set": {"is_highlighted": False, "requires_action": False}},
    )


def ensure_highlighted_extension_notification(
    db: DatabaseManager,
    *,
    grant: dict[str, Any],
    title: str,
    message: str,
) -> None:
    """Ensure at least one unread highlighted doctorQr notification exists for an ignored extension."""
    grant_id = str(grant["_id"])
    profile_id = str(grant["profile_id"])
    recipients = resolve_notification_recipients(db, profile_id, grant)
    for recipient_id in recipients:
        existing = db.col(COL_NOTIFICATIONS).find_one(
            {
                "grant_id": grant_id,
                "recipient_user_id": recipient_id,
                "type": NOTIFICATION_TYPE_DOCTOR_QR,
                "is_read": False,
                "is_highlighted": True,
                "requires_action": True,
            }
        )
        if not existing:
            create_doctor_qr_notification(
                db,
                recipient_user_id=recipient_id,
                profile_id=profile_id,
                grant_id=grant_id,
                action_type=NotificationActionType.EXTENSION_IGNORED,
                title=title,
                message=message,
                is_highlighted=True,
                requires_action=True,
            )
