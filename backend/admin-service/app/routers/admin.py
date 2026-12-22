"""System Admin REST endpoints strictly gated on role == 'system_admin'."""
from __future__ import annotations

import csv
import io
from typing import Any
from uuid import uuid4

from fastapi import APIRouter, Depends, HTTPException, Query, Request
from fastapi.responses import StreamingResponse
from passlib.context import CryptContext

from app.auth import create_admin_token, require_system_admin
from app.config import settings
from app.db import get_db, utc_now_iso, write_admin_audit
from app.schemas import (
    AdminLoginRequest,
    BiomarkerUpsertRequest,
    BroadcastRequest,
    GrantRevokeRequest,
    LabCreateRequest,
    LabStatusUpdateRequest,
    TicketReplyRequest,
    UserRoleUpdateRequest,
    UserStatusUpdateRequest,
)

router = APIRouter(prefix="/api/v1/admin", tags=["system_admin"])
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


def _client_ip(request: Request) -> str:
    return request.client.host if request.client else "unknown"


@router.post("/auth/login")
def admin_login(body: AdminLoginRequest, request: Request) -> dict[str, Any]:
    db = get_db()
    ident = body.identifier.strip().lower()
    user = db["users"].find_one(
        {"$or": [{"email": ident}, {"username": ident}], "role": "system_admin"}
    )
    if not user or user.get("status") != "active":
        raise HTTPException(status_code=401, detail="Invalid system_admin credentials.")

    pw_hash = user.get("password_hash", "")
    valid = False
    if pw_hash and pw_hash.startswith("$2"):
        try:
            valid = pwd_context.verify(body.password, pw_hash)
        except Exception:
            valid = False
    elif settings.dev_mode:
        # Allow seeded placeholder hash during local dev only
        valid = len(body.password) >= 4

    if not valid:
        raise HTTPException(status_code=401, detail="Invalid system_admin credentials.")

    token = create_admin_token(user)
    safe_user = {k: v for k, v in user.items() if k != "password_hash"}
    write_admin_audit(
        db,
        admin_user_id=str(user["_id"]),
        admin_label=f"{user.get('username')} ({user.get('full_name')})",
        action_type="ADMIN_LOGIN_SUCCESS",
        details={"role": "system_admin"},
        ip_address=_client_ip(request),
    )
    return {"access_token": token, "token_type": "bearer", "user": safe_user}


@router.get("/overview")
def get_overview(admin: dict[str, Any] = Depends(require_system_admin)) -> dict[str, Any]:
    db = get_db()
    return {
        "users_total": db["users"].count_documents({}),
        "users_active": db["users"].count_documents({"status": "active"}),
        "labs_verified": db["labs"].count_documents({"status": "verified"}),
        "labs_pending": db["labs"].count_documents({"status": "pending"}),
        "tickets_open": db["support_tickets"].count_documents({"is_resolved": False}),
        "catalog_count": db["biomarker_catalog"].count_documents({}),
        "grants_active": db["temporary_access_grants"].count_documents({"is_revoked": False}),
        "reports_total": db["reports"].count_documents({"deleted_at": None}),
        "lab_deliveries_total": db["lab_deliveries"].count_documents({}),
        "admin_id": admin["_id"],
    }


# ---------------------------------------------------------------------------
# Partner Labs Governance (biolens.labs + biolens.lab_deliveries)
# ---------------------------------------------------------------------------
@router.get("/labs")
def list_labs(
    status_filter: str | None = Query(default=None, alias="status"),
    _admin: dict[str, Any] = Depends(require_system_admin),
) -> list[dict[str, Any]]:
    db = get_db()
    query: dict[str, Any] = {}
    if status_filter:
        query["status"] = status_filter
    return list(db["labs"].find(query).sort("created_at", -1))


@router.post("/labs")
def create_lab(
    body: LabCreateRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
) -> dict[str, Any]:
    db = get_db()
    now = utc_now_iso()
    doc = {
        "_id": f"lab_{uuid4().hex[:10]}",
        **body.model_dump(),
        "admin_user_ids": [],
        "approved_by_admin_id": admin["_id"] if body.status == "verified" else None,
        "approved_at": now if body.status == "verified" else None,
        "created_at": now,
        "updated_at": now,
    }
    db["labs"].insert_one(doc)
    write_admin_audit(
        db,
        admin_user_id=admin["_id"],
        admin_label=f"{admin['username']} ({admin.get('full_name', '')})",
        action_type="LAB_REGISTERED",
        details={"lab_id": doc["_id"], "lab_name": body.lab_name},
        ip_address=_client_ip(request),
    )
    return doc


@router.patch("/labs/{lab_id}/status")
def update_lab_status(
    lab_id: str,
    body: LabStatusUpdateRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
) -> dict[str, Any]:
    db = get_db()
    existing = db["labs"].find_one({"_id": lab_id})
    if not existing:
        raise HTTPException(status_code=404, detail="Laboratory not found.")
    now = utc_now_iso()
    update_fields: dict[str, Any] = {"status": body.status, "updated_at": now}
    if body.status == "verified":
        update_fields["approved_by_admin_id"] = admin["_id"]
        update_fields["approved_at"] = now
    db["labs"].update_one({"_id": lab_id}, {"$set": update_fields})
    write_admin_audit(
        db,
        admin_user_id=admin["_id"],
        admin_label=f"{admin['username']} ({admin.get('full_name', '')})",
        action_type=f"LAB_{body.status.upper()}",
        details={
            "lab_id": lab_id,
            "previous_status": existing.get("status"),
            "new_status": body.status,
            "reason": body.reason,
        },
        ip_address=_client_ip(request),
    )
    return db["labs"].find_one({"_id": lab_id}) or {}


@router.get("/labs/{lab_id}/deliveries")
def list_lab_deliveries(
    lab_id: str,
    _admin: dict[str, Any] = Depends(require_system_admin),
) -> list[dict[str, Any]]:
    db = get_db()
    return list(db["lab_deliveries"].find({"lab_id": lab_id}).sort("delivered_at", -1).limit(100))


# ---------------------------------------------------------------------------
# User & Role Governance (biolens.users — strictly metadata, zero medical data)
# ---------------------------------------------------------------------------
@router.get("/users")
def list_users(
    role: str | None = None,
    status_filter: str | None = Query(default=None, alias="status"),
    _admin: dict[str, Any] = Depends(require_system_admin),
) -> list[dict[str, Any]]:
    db = get_db()
    query: dict[str, Any] = {}
    if role:
        query["role"] = role
    if status_filter:
        query["status"] = status_filter
    # PDPA projection: never return password_hash
    return list(db["users"].find(query, {"password_hash": 0}).sort("created_at", -1).limit(200))


@router.patch("/users/{user_id}/status")
def update_user_status(
    user_id: str,
    body: UserStatusUpdateRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
) -> dict[str, Any]:
    if user_id == admin["_id"] and body.status == "disabled":
        raise HTTPException(status_code=400, detail="Self-lockout prevented: cannot disable your own account.")
    db = get_db()
    target = db["users"].find_one({"_id": user_id}, {"password_hash": 0})
    if not target:
        raise HTTPException(status_code=404, detail="User not found.")
    db["users"].update_one(
        {"_id": user_id},
        {"$set": {"status": body.status, "updated_at": utc_now_iso()}},
    )
    write_admin_audit(
        db,
        admin_user_id=admin["_id"],
        admin_label=f"{admin['username']} ({admin.get('full_name', '')})",
        action_type="USER_STATUS_UPDATED",
        details={
            "target_user_id": user_id,
            "previous_status": target.get("status"),
            "new_status": body.status,
            "reason": body.reason,
        },
        ip_address=_client_ip(request),
    )
    return db["users"].find_one({"_id": user_id}, {"password_hash": 0}) or {}


@router.patch("/users/{user_id}/role")
def update_user_role(
    user_id: str,
    body: UserRoleUpdateRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
) -> dict[str, Any]:
    if user_id == admin["_id"] and body.role != "system_admin":
        raise HTTPException(status_code=400, detail="Cannot demote your own system_admin role.")
    db = get_db()
    target = db["users"].find_one({"_id": user_id}, {"password_hash": 0})
    if not target:
        raise HTTPException(status_code=404, detail="User not found.")
    db["users"].update_one(
        {"_id": user_id},
        {
            "$set": {
                "role": body.role,
                "lab_id": body.lab_id if body.role == "lab_admin" else None,
                "updated_at": utc_now_iso(),
            }
        },
    )
    write_admin_audit(
        db,
        admin_user_id=admin["_id"],
        admin_label=f"{admin['username']} ({admin.get('full_name', '')})",
        action_type="USER_ROLE_UPDATED",
        details={
            "target_user_id": user_id,
            "previous_role": target.get("role"),
            "new_role": body.role,
            "lab_id": body.lab_id,
            "reason": body.reason,
        },
        ip_address=_client_ip(request),
    )
    return db["users"].find_one({"_id": user_id}, {"password_hash": 0}) or {}


# ---------------------------------------------------------------------------
# Biomarker Clinical Dictionary (biolens.biomarker_catalog)
# ---------------------------------------------------------------------------
@router.get("/biomarker-catalog")
def list_biomarkers(_admin: dict[str, Any] = Depends(require_system_admin)) -> list[dict[str, Any]]:
    db = get_db()
    return list(db["biomarker_catalog"].find({}).sort("canonical_key", 1))


@router.put("/biomarker-catalog/{canonical_key}")
def upsert_biomarker(
    canonical_key: str,
    body: BiomarkerUpsertRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
) -> dict[str, Any]:
    db = get_db()
    clean_key = canonical_key.strip().lower()
    lower_syns = {s.strip().lower() for s in body.synonyms if s.strip()}

    # Prevent synonym collisions with other biomarkers
    for other in db["biomarker_catalog"].find({"canonical_key": {"$ne": clean_key}}):
        for syn in other.get("synonyms", []):
            if str(syn).strip().lower() in lower_syns:
                raise HTTPException(
                    status_code=409,
                    detail=f"Synonym '{syn}' is already claimed by '{other.get('canonical_key')}'.",
                )

    doc = {
        "_id": clean_key,
        **body.model_dump(),
        "canonical_key": clean_key,
        "updated_at": utc_now_iso(),
    }
    db["biomarker_catalog"].replace_one({"canonical_key": clean_key}, doc, upsert=True)
    write_admin_audit(
        db,
        admin_user_id=admin["_id"],
        admin_label=f"{admin['username']} ({admin.get('full_name', '')})",
        action_type="BIOMARKER_CATALOG_UPSERTED",
        details={"canonical_key": clean_key, "synonyms_count": len(body.synonyms)},
        ip_address=_client_ip(request),
    )
    return doc


# ---------------------------------------------------------------------------
# Customer Support Desk (biolens.support_tickets + biolens.notifications)
# ---------------------------------------------------------------------------
@router.get("/support-tickets")
def list_tickets(_admin: dict[str, Any] = Depends(require_system_admin)) -> list[dict[str, Any]]:
    db = get_db()
    return list(db["support_tickets"].find({}).sort("created_at", -1).limit(200))


@router.post("/support-tickets/{ticket_id}/reply")
def reply_ticket(
    ticket_id: str,
    body: TicketReplyRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
) -> dict[str, Any]:
    db = get_db()
    ticket = db["support_tickets"].find_one({"_id": ticket_id})
    if not ticket:
        raise HTTPException(status_code=404, detail="Support ticket not found.")
    now = utc_now_iso()
    db["support_tickets"].update_one(
        {"_id": ticket_id},
        {
            "$set": {
                "admin_reply": body.admin_reply.strip(),
                "responded_by_admin_id": admin["_id"],
                "is_resolved": body.is_resolved,
                "status": "resolved" if body.is_resolved else "in_review",
                "updated_at": now,
            }
        },
    )
    # Push in-app notification for Mobile & User Web App
    db["notifications"].insert_one(
        {
            "_id": f"notif_{uuid4().hex[:10]}",
            "user_id": ticket["user_id"],
            "icon_type": "aiAnalysis",
            "title": "Support Ticket Reply",
            "subtitle": f"A system admin responded to: {ticket.get('subject', ticket_id)}",
            "related_entity_type": "support_ticket",
            "related_entity_id": ticket_id,
            "is_read": False,
            "read_at": None,
            "created_at": now,
        }
    )
    write_admin_audit(
        db,
        admin_user_id=admin["_id"],
        admin_label=f"{admin['username']} ({admin.get('full_name', '')})",
        action_type="SUPPORT_TICKET_RESPONDED",
        details={"ticket_id": ticket_id, "is_resolved": body.is_resolved},
        ip_address=_client_ip(request),
    )
    return db["support_tickets"].find_one({"_id": ticket_id}) or {}


# ---------------------------------------------------------------------------
# Audit Logs & Doctor Share Oversight (biolens.audit_logs + temporary_access_grants)
# ---------------------------------------------------------------------------
@router.get("/audit-logs")
def list_audit_logs(
    category: str | None = None,
    limit: int = Query(default=150, le=500),
    _admin: dict[str, Any] = Depends(require_system_admin),
) -> list[dict[str, Any]]:
    db = get_db()
    query: dict[str, Any] = {}
    if category and category != "ALL":
        query["event_category"] = category
    return list(db["audit_logs"].find(query).sort("timestamp", -1).limit(limit))


@router.get("/audit-logs/export.csv")
def export_audit_logs_csv(
    category: str | None = None,
    _admin: dict[str, Any] = Depends(require_system_admin),
) -> StreamingResponse:
    db = get_db()
    query: dict[str, Any] = {}
    if category and category != "ALL":
        query["event_category"] = category
    docs = list(db["audit_logs"].find(query).sort("timestamp", -1).limit(1000))
    buf = io.StringIO()
    writer = csv.writer(buf)
    writer.writerow(["_id", "timestamp", "event_category", "action_type", "actor_user_id", "details"])
    for d in docs:
        writer.writerow(
            [
                d.get("_id", ""),
                d.get("timestamp", ""),
                d.get("event_category", ""),
                d.get("action_type", ""),
                d.get("actor_user_id", ""),
                str(d.get("details", {})),
            ]
        )
    buf.seek(0)
    return StreamingResponse(
        iter([buf.getvalue()]),
        media_type="text/csv",
        headers={"Content-Disposition": "attachment; filename=biolens_audit_logs.csv"},
    )


@router.get("/doctor-grants")
def list_doctor_grants(_admin: dict[str, Any] = Depends(require_system_admin)) -> list[dict[str, Any]]:
    db = get_db()
    # Project out raw otp_hash; return only safe compliance metadata
    return list(
        db["temporary_access_grants"]
        .find({}, {"otp_hash": 0})
        .sort("created_at", -1)
        .limit(100)
    )


@router.post("/doctor-grants/{grant_id}/revoke")
def emergency_revoke_grant(
    grant_id: str,
    body: GrantRevokeRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
) -> dict[str, Any]:
    db = get_db()
    grant = db["temporary_access_grants"].find_one({"_id": grant_id})
    if not grant:
        raise HTTPException(status_code=404, detail="Doctor Share grant not found.")
    now = utc_now_iso()
    db["temporary_access_grants"].update_one(
        {"_id": grant_id},
        {"$set": {"is_revoked": True, "revoked_at": now, "revoked_by_admin": True}},
    )
    write_admin_audit(
        db,
        admin_user_id=admin["_id"],
        admin_label=f"{admin['username']} ({admin.get('full_name', '')})",
        action_type="DOCTOR_GRANT_EMERGENCY_REVOKED",
        details={"grant_id": grant_id, "reason": body.reason},
        grant_id=grant_id,
        profile_id=grant.get("profile_id"),
        ip_address=_client_ip(request),
    )
    return {"status": "revoked", "grant_id": grant_id, "revoked_at": now}


# ---------------------------------------------------------------------------
# System Broadcasts (biolens.notifications)
# ---------------------------------------------------------------------------
@router.post("/broadcasts")
def send_broadcast(
    body: BroadcastRequest,
    request: Request,
    admin: dict[str, Any] = Depends(require_system_admin),
) -> dict[str, Any]:
    db = get_db()
    user_query: dict[str, Any] = {"status": "active"}
    if body.target_audience == "patients":
        user_query["role"] = "patient"
    elif body.target_audience == "lab_admins":
        user_query["role"] = "lab_admin"

    recipients = list(db["users"].find(user_query, {"_id": 1}))
    now = utc_now_iso()
    if recipients:
        docs = [
            {
                "_id": f"notif_{uuid4().hex[:12]}",
                "user_id": u["_id"],
                "icon_type": body.icon_type,
                "title": body.title,
                "subtitle": body.subtitle,
                "related_entity_type": "system_broadcast",
                "related_entity_id": None,
                "is_read": False,
                "read_at": None,
                "created_at": now,
            }
            for u in recipients
        ]
        db["notifications"].insert_many(docs)

    write_admin_audit(
        db,
        admin_user_id=admin["_id"],
        admin_label=f"{admin['username']} ({admin.get('full_name', '')})",
        action_type="SYSTEM_BROADCAST_SENT",
        details={
            "target_audience": body.target_audience,
            "recipient_count": len(recipients),
            "title": body.title,
        },
        ip_address=_client_ip(request),
    )
    return {"status": "dispatched", "recipient_count": len(recipients), "created_at": now}
