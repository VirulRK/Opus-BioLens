"""Business logic service layer for BioLens System Admin governance workflows.

Separates domain validation, RBAC guardrails, audit-log creation, and CSV export
sanitization from HTTP routing and MongoDB persistence.
"""

from __future__ import annotations

import csv
import io
import logging
from typing import Any
from uuid import uuid4

from fastapi import Depends
from passlib.context import CryptContext

from app.auth import create_admin_token
from app.config import Settings, get_settings
from app.constants import (
    CSV_EXPORT_LIMIT,
    CSV_FORMULA_PREFIXES,
    DEFAULT_ADMIN_USER_AGENT,
    MIN_DEV_PASSWORD_LENGTH,
    AuditCategory,
    BroadcastAudience,
    LabStatus,
    UserRole,
    UserStatus,
)
from app.db import AdminRepository, get_admin_repository, serialize_doc, to_iso_utc, utc_now
from app.errors import AdminServiceError
from app.schemas import (
    AdminLoginRequest,
    AdminLoginResponse,
    BiomarkerUpsertRequest,
    BroadcastRequest,
    BroadcastResponse,
    LabCreateRequest,
    LabStatusUpdateRequest,
    OverviewResponse,
    PlatformConfigRequest,
    RevokeGrantRequest,
    RevokeGrantResponse,
    TicketReplyRequest,
    UserRoleUpdateRequest,
    UserStatusUpdateRequest,
)

logger = logging.getLogger(__name__)
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


def sanitize_csv_cell(value: Any) -> str:
    """Neutralize leading spreadsheet formula characters to prevent CSV injection."""
    text = "" if value is None else str(value)
    if text and text[0] in CSV_FORMULA_PREFIXES:
        return f"'{text}"
    return text


def build_audit_logs_csv(docs: list[dict[str, Any]]) -> str:
    """Serialize audit log records into a formula-safe CSV string."""
    buf = io.StringIO()
    writer = csv.writer(buf)
    writer.writerow(
        ["_id", "timestamp", "event_category", "action_type", "actor_user_id", "summary", "details"]
    )
    for doc in docs:
        writer.writerow(
            [
                sanitize_csv_cell(doc.get("_id", "")),
                sanitize_csv_cell(doc.get("timestamp") or doc.get("created_at", "")),
                sanitize_csv_cell(doc.get("event_category") or doc.get("category", "")),
                sanitize_csv_cell(doc.get("action_type") or doc.get("event_type", "")),
                sanitize_csv_cell(doc.get("actor_user_id") or doc.get("actor_id", "")),
                sanitize_csv_cell(doc.get("summary", "")),
                sanitize_csv_cell(doc.get("details") or doc.get("metadata", {})),
            ]
        )
    return buf.getvalue()


class AdminService:
    """Encapsulates all System Admin domain rules and audit trails."""

    def __init__(self, repo: AdminRepository, settings: Settings) -> None:
        self._repo = repo
        self._settings = settings

    @staticmethod
    def _admin_label(admin: dict[str, Any]) -> str:
        full_name = admin.get("full_name", "")
        return f"{admin.get('username', 'admin')} ({full_name})".strip()

    def _record_audit(
        self,
        *,
        admin: dict[str, Any],
        action_type: str,
        target_id: str,
        summary: str,
        ip_address: str,
        reason: str | None = None,
        details: dict[str, Any] | None = None,
    ) -> dict[str, Any]:
        """Write an immutable audit entry with a native UTC BSON datetime timestamp."""
        now = utc_now()
        doc: dict[str, Any] = {
            "_id": f"audit_{uuid4().hex[:10]}",
            "event_category": AuditCategory.ADMIN_ACTION.value,
            "category": AuditCategory.ADMIN_ACTION.value,
            "action_type": action_type,
            "event_type": action_type,
            "actor_user_id": str(admin["_id"]),
            "actor_id": str(admin["_id"]),
            "actor_label": self._admin_label(admin),
            "target_id": target_id,
            "summary": summary,
            "reason": reason,
            "ip_address": ip_address,
            "actor_metadata": {
                "ip_address": ip_address,
                "user_agent": DEFAULT_ADMIN_USER_AGENT,
            },
            "details": details or {},
            "metadata": details or {},
            "timestamp": now,
            "created_at": now,
        }
        return self._repo.insert_audit_log(doc)

    # --- Auth & Overview ---
    def authenticate_admin(self, body: AdminLoginRequest, ip_address: str) -> AdminLoginResponse:
        """Verify system_admin credentials, check lockout/status, and issue a JWT."""
        user = self._repo.find_system_admin_for_login(body.email)
        if not user or user.get("status") != UserStatus.ACTIVE.value:
            raise AdminServiceError("invalid_credentials", "Invalid system_admin credentials.", 401)
        if user.get("is_locked"):
            raise AdminServiceError(
                "account_locked", "This administrator account is currently locked.", 403
            )

        pw_hash = str(user.get("password_hash", ""))
        valid = False
        if pw_hash.startswith("$2"):
            try:
                valid = pwd_context.verify(body.password, pw_hash)
            except Exception as exc:
                logger.warning("Password verification backend error: %s", exc)
                valid = False
        elif self._settings.dev_mode and pw_hash == "DEV_SEEDED_ACCOUNT":
            valid = len(body.password) >= MIN_DEV_PASSWORD_LENGTH

        if not valid:
            raise AdminServiceError("invalid_credentials", "Invalid system_admin credentials.", 401)

        token = create_admin_token(user, self._settings)
        safe_user = serialize_doc({k: v for k, v in user.items() if k != "password_hash"}) or {}
        self._record_audit(
            admin=safe_user,
            action_type="ADMIN_LOGIN_SUCCESS",
            target_id=str(safe_user["_id"]),
            summary=f"System admin @{safe_user.get('username')} signed in",
            ip_address=ip_address,
            details={"role": UserRole.SYSTEM_ADMIN.value},
        )
        return AdminLoginResponse(access_token=token, admin=safe_user)

    def get_overview(self, admin: dict[str, Any]) -> OverviewResponse:
        """Return live platform governance counters."""
        counts = self._repo.get_overview_counts()
        return OverviewResponse(**counts, admin_id=str(admin["_id"]))

    # --- Partner Labs ---
    def list_labs(self, status_filter: str | None) -> list[dict[str, Any]]:
        """List partner laboratories with optional status filter."""
        return self._repo.list_labs(status=status_filter)

    def register_lab(
        self, body: LabCreateRequest, admin: dict[str, Any], ip_address: str
    ) -> dict[str, Any]:
        """Register a new partner laboratory and log the governance event."""
        now = utc_now()
        doc: dict[str, Any] = {
            "_id": f"lab_{uuid4().hex[:10]}",
            "name": body.name,
            "accreditation_number": body.accreditation_number.upper(),
            "status": body.status.value,
            "contact_email": body.contact_email,
            "contact_phone": body.contact_phone,
            "branches": [branch.model_dump() for branch in body.branches],
            "assigned_lab_admin_ids": [],
            "approved_by_admin_id": (
                str(admin["_id"]) if body.status == LabStatus.VERIFIED else None
            ),
            "verified_at": now if body.status == LabStatus.VERIFIED else None,
            "suspension_reason": None,
            "created_at": now,
            "updated_at": now,
        }
        created = self._repo.insert_lab(doc)
        self._record_audit(
            admin=admin,
            action_type="LAB_REGISTERED",
            target_id=created["_id"],
            summary=f"Registered partner lab {body.name} ({doc['accreditation_number']})",
            ip_address=ip_address,
            details={"lab_id": created["_id"], "lab_name": body.name},
        )
        return created

    def update_lab_status(
        self, lab_id: str, body: LabStatusUpdateRequest, admin: dict[str, Any], ip_address: str
    ) -> dict[str, Any]:
        """Approve, suspend, or return a partner laboratory to pending status."""
        existing = self._repo.find_lab_by_id(lab_id)
        if not existing:
            raise AdminServiceError("lab_not_found", "Laboratory not found.", 404)

        now = utc_now()
        update_fields: dict[str, Any] = {
            "status": body.status.value,
            "updated_at": now,
            "suspension_reason": body.reason if body.status == LabStatus.SUSPENDED else None,
        }
        if body.status == LabStatus.VERIFIED:
            update_fields["approved_by_admin_id"] = str(admin["_id"])
            update_fields["verified_at"] = now

        updated = self._repo.update_lab_fields(lab_id, update_fields) or {}
        self._record_audit(
            admin=admin,
            action_type=f"LAB_{body.status.value.upper()}",
            target_id=lab_id,
            summary=f"Changed {existing.get('name', lab_id)} status to {body.status.value}",
            ip_address=ip_address,
            reason=body.reason,
            details={
                "lab_id": lab_id,
                "previous_status": existing.get("status"),
                "new_status": body.status.value,
            },
        )
        return updated

    def assign_lab_admin(
        self, lab_id: str, user_id: str, admin: dict[str, Any], ip_address: str
    ) -> dict[str, Any]:
        """Link an existing user as a Lab Admin for a partner laboratory."""
        lab = self._repo.find_lab_by_id(lab_id)
        if not lab:
            raise AdminServiceError("lab_not_found", "Laboratory not found.", 404)
        user = self._repo.find_user_by_id(user_id)
        if not user:
            raise AdminServiceError("user_not_found", "User not found.", 404)

        now = utc_now()
        updated_lab = self._repo.add_lab_admin(lab_id, user_id, now) or {}
        self._repo.update_user_fields(
            user_id, {"role": UserRole.LAB_ADMIN.value, "lab_id": lab_id, "updated_at": now}
        )
        self._record_audit(
            admin=admin,
            action_type="LAB_ADMIN_ASSIGNED",
            target_id=lab_id,
            summary=f"Assigned @{user.get('username')} as Lab Admin for {lab.get('name')}",
            ip_address=ip_address,
            details={"lab_id": lab_id, "user_id": user_id},
        )
        return updated_lab

    def revoke_lab_admin(
        self, lab_id: str, user_id: str, admin: dict[str, Any], ip_address: str
    ) -> dict[str, Any]:
        """Remove a Lab Admin assignment from a partner laboratory."""
        lab = self._repo.find_lab_by_id(lab_id)
        if not lab:
            raise AdminServiceError("lab_not_found", "Laboratory not found.", 404)

        now = utc_now()
        updated_lab = self._repo.remove_lab_admin(lab_id, user_id, now) or {}
        self._repo.update_user_fields(user_id, {"lab_id": None, "updated_at": now})
        self._record_audit(
            admin=admin,
            action_type="LAB_ADMIN_REVOKED",
            target_id=lab_id,
            summary=f"Revoked Lab Admin {user_id} from {lab.get('name')}",
            ip_address=ip_address,
            details={"lab_id": lab_id, "user_id": user_id},
        )
        return updated_lab

    def list_lab_deliveries(self, lab_id: str) -> list[dict[str, Any]]:
        """List recent report deliveries pushed by a partner laboratory."""
        return self._repo.list_lab_deliveries(lab_id)

    # --- Users & RBAC ---
    def list_users(self, role: str | None, status_filter: str | None) -> list[dict[str, Any]]:
        """List user accounts with PDPA-safe metadata projection."""
        return self._repo.list_users(role=role, status=status_filter)

    def update_user_status(
        self, user_id: str, body: UserStatusUpdateRequest, admin: dict[str, Any], ip_address: str
    ) -> dict[str, Any]:
        """Activate or disable a user account with self-lockout and last-admin guards."""
        if user_id == str(admin["_id"]) and body.status == UserStatus.DISABLED:
            raise AdminServiceError(
                "self_lockout_prevented",
                "Self-lockout prevented: cannot disable your own active admin account.",
                400,
            )
        target = self._repo.find_user_by_id(user_id)
        if not target:
            raise AdminServiceError("user_not_found", "User not found.", 404)

        if (
            target.get("role") == UserRole.SYSTEM_ADMIN.value
            and body.status == UserStatus.DISABLED
            and self._repo.count_active_system_admins() <= 1
        ):
            raise AdminServiceError(
                "last_admin_guard",
                "At least one active system_admin account must remain enabled.",
                400,
            )

        updated = (
            self._repo.update_user_fields(
                user_id, {"status": body.status.value, "updated_at": utc_now()}
            )
            or {}
        )
        self._record_audit(
            admin=admin,
            action_type="USER_STATUS_UPDATED",
            target_id=user_id,
            summary=f"Updated @{target.get('username')} status to {body.status.value}",
            ip_address=ip_address,
            reason=body.reason,
            details={
                "target_user_id": user_id,
                "previous_status": target.get("status"),
                "new_status": body.status.value,
            },
        )
        return updated

    def update_user_role(
        self, user_id: str, body: UserRoleUpdateRequest, admin: dict[str, Any], ip_address: str
    ) -> dict[str, Any]:
        """Update a user's RBAC role while keeping laboratory admin links consistent."""
        if user_id == str(admin["_id"]) and body.role != UserRole.SYSTEM_ADMIN:
            raise AdminServiceError(
                "self_demotion_prevented",
                "Cannot demote your own system_admin role.",
                400,
            )
        target = self._repo.find_user_by_id(user_id)
        if not target:
            raise AdminServiceError("user_not_found", "User not found.", 404)

        if (
            target.get("role") == UserRole.SYSTEM_ADMIN.value
            and body.role != UserRole.SYSTEM_ADMIN
            and self._repo.count_active_system_admins() <= 1
        ):
            raise AdminServiceError(
                "last_admin_guard",
                "At least one active system_admin account must remain.",
                400,
            )

        now = utc_now()
        resolved_lab_id = body.lab_id if body.role == UserRole.LAB_ADMIN else None
        if resolved_lab_id and not self._repo.find_lab_by_id(resolved_lab_id):
            raise AdminServiceError("lab_not_found", "Assigned laboratory does not exist.", 404)

        self._repo.remove_user_from_all_labs(user_id, now)
        if resolved_lab_id:
            self._repo.add_lab_admin(resolved_lab_id, user_id, now)

        updated = (
            self._repo.update_user_fields(
                user_id,
                {"role": body.role.value, "lab_id": resolved_lab_id, "updated_at": now},
            )
            or {}
        )
        self._record_audit(
            admin=admin,
            action_type="USER_ROLE_UPDATED",
            target_id=user_id,
            summary=f"Changed @{target.get('username')} role to {body.role.value}",
            ip_address=ip_address,
            reason=body.reason,
            details={
                "target_user_id": user_id,
                "previous_role": target.get("role"),
                "new_role": body.role.value,
                "lab_id": resolved_lab_id,
            },
        )
        return updated

    def unlock_user(self, user_id: str, admin: dict[str, Any], ip_address: str) -> dict[str, Any]:
        """Clear failed-login lockout flags for a locked user account."""
        target = self._repo.find_user_by_id(user_id)
        if not target:
            raise AdminServiceError("user_not_found", "User not found.", 404)

        updated = (
            self._repo.update_user_fields(
                user_id,
                {"is_locked": False, "failed_login_attempts": 0, "updated_at": utc_now()},
            )
            or {}
        )
        self._record_audit(
            admin=admin,
            action_type="USER_UNLOCKED",
            target_id=user_id,
            summary=f"Unlocked @{target.get('username')} and reset failed login counter",
            ip_address=ip_address,
            details={"target_user_id": user_id},
        )
        return updated

    # --- Biomarker Catalog ---
    def list_biomarkers(self) -> list[dict[str, Any]]:
        """List all canonical biomarker dictionary entries."""
        return self._repo.list_catalog()

    def _assert_no_synonym_collision(self, clean_key: str, synonyms: list[str]) -> None:
        incoming = {syn.strip().lower() for syn in synonyms if syn.strip()}
        if not incoming:
            return
        for other in self._repo.list_catalog():
            if other.get("canonical_key") == clean_key:
                continue
            for existing_syn in other.get("synonyms", []):
                if str(existing_syn).strip().lower() in incoming:
                    owner_key = other.get("canonical_key")
                    raise AdminServiceError(
                        "synonym_conflict",
                        f"Synonym '{existing_syn}' is already claimed by '{owner_key}'.",
                        409,
                    )

    def upsert_biomarker(
        self,
        canonical_key: str,
        body: BiomarkerUpsertRequest,
        admin: dict[str, Any],
        ip_address: str,
    ) -> dict[str, Any]:
        """Create or update a canonical biomarker entry while preventing synonym collisions."""
        clean_key = canonical_key.strip().lower().replace(" ", "_")
        deduped_synonyms = list(dict.fromkeys(s.strip() for s in body.synonyms if s.strip()))
        self._assert_no_synonym_collision(clean_key, deduped_synonyms)

        fields = {
            **body.model_dump(),
            "canonical_key": clean_key,
            "synonyms": deduped_synonyms,
            "updated_at": utc_now(),
        }
        saved = self._repo.upsert_catalog(clean_key, fields)
        self._record_audit(
            admin=admin,
            action_type="BIOMARKER_CATALOG_UPSERTED",
            target_id=clean_key,
            summary=f"Saved biomarker {body.display_name} ({clean_key})",
            ip_address=ip_address,
            details={"canonical_key": clean_key, "synonyms_count": len(deduped_synonyms)},
        )
        return saved

    def add_biomarker_synonym(
        self, canonical_key: str, synonym: str, admin: dict[str, Any], ip_address: str
    ) -> dict[str, Any]:
        """Append a single OCR synonym onto an existing canonical biomarker."""
        clean_key = canonical_key.strip().lower()
        existing = self._repo.find_catalog_by_key(clean_key)
        if not existing:
            raise AdminServiceError("biomarker_not_found", "Target biomarker not found.", 404)

        self._assert_no_synonym_collision(clean_key, [synonym])
        updated_synonyms = list(dict.fromkeys([*existing.get("synonyms", []), synonym]))
        saved = self._repo.upsert_catalog(
            clean_key, {"synonyms": updated_synonyms, "updated_at": utc_now()}
        )
        self._record_audit(
            admin=admin,
            action_type="CATALOG_SYNONYM_MAPPED",
            target_id=clean_key,
            summary=f"Mapped OCR synonym '{synonym}' -> {clean_key}",
            ip_address=ip_address,
            details={"canonical_key": clean_key, "synonym": synonym},
        )
        return saved

    def delete_biomarker(
        self, canonical_key: str, reason: str, admin: dict[str, Any], ip_address: str
    ) -> dict[str, bool]:
        """Remove a biomarker entry from biomarker_catalog and record an audit trail."""
        clean_key = canonical_key.strip().lower()
        if not self._repo.delete_catalog(clean_key):
            raise AdminServiceError("biomarker_not_found", "Biomarker not found.", 404)
        self._record_audit(
            admin=admin,
            action_type="CATALOG_BIOMARKER_DELETED",
            target_id=clean_key,
            summary=f"Removed biomarker '{clean_key}' from catalog",
            ip_address=ip_address,
            reason=reason,
            details={"canonical_key": clean_key},
        )
        return {"deleted": True}

    # --- Support Tickets ---
    def list_tickets(self) -> list[dict[str, Any]]:
        """List customer support tickets ordered newest first."""
        return self._repo.list_tickets()

    def reply_ticket(
        self, ticket_id: str, body: TicketReplyRequest, admin: dict[str, Any], ip_address: str
    ) -> dict[str, Any]:
        """Save an admin reply to a support ticket and notify the ticket owner."""
        ticket = self._repo.find_ticket_by_id(ticket_id)
        if not ticket:
            raise AdminServiceError("ticket_not_found", "Support ticket not found.", 404)

        now = utc_now()
        updated = (
            self._repo.update_ticket_fields(
                ticket_id,
                {
                    "admin_reply": body.admin_reply,
                    "responded_by_admin_id": str(admin["_id"]),
                    "responded_at": now,
                    "is_resolved": body.is_resolved,
                    "status": "resolved" if body.is_resolved else "in_review",
                    "updated_at": now,
                },
            )
            or {}
        )
        if ticket.get("user_id"):
            self._repo.insert_notifications(
                [
                    {
                        "_id": f"notif_{uuid4().hex[:10]}",
                        "user_id": ticket["user_id"],
                        "icon_type": "aiAnalysis",
                        "title": "Support Ticket Reply",
                        "subtitle": (
                            f"A system admin responded to: {ticket.get('subject', ticket_id)}"
                        ),
                        "related_entity_type": "support_ticket",
                        "related_entity_id": ticket_id,
                        "is_read": False,
                        "read_at": None,
                        "created_at": now,
                    }
                ]
            )
        self._record_audit(
            admin=admin,
            action_type="SUPPORT_TICKET_RESPONDED",
            target_id=ticket_id,
            summary=f"Responded to ticket {ticket.get('ticket_code', ticket_id)}",
            ip_address=ip_address,
            details={"ticket_id": ticket_id, "is_resolved": body.is_resolved},
        )
        return updated

    # --- Audit Logs & Doctor Share Grants ---
    def list_audit_logs(self, category: str | None, limit: int) -> list[dict[str, Any]]:
        """Return recent audit log entries."""
        return self._repo.list_audit_logs(category=category, limit=limit)

    def export_audit_logs_csv(self, category: str | None) -> str:
        """Build a formula-safe CSV export of audit logs."""
        docs = self._repo.list_audit_logs(category=category, limit=CSV_EXPORT_LIMIT)
        return build_audit_logs_csv(docs)

    def list_doctor_grants(self) -> list[dict[str, Any]]:
        """List Doctor Share passes without exposing raw OTP hashes."""
        return self._repo.list_doctor_grants()

    def emergency_revoke_grant(
        self, grant_id: str, body: RevokeGrantRequest, admin: dict[str, Any], ip_address: str
    ) -> RevokeGrantResponse:
        """Immediately revoke a Doctor Share pass and log the emergency action."""
        grant = self._repo.find_grant_by_id(grant_id)
        if not grant:
            raise AdminServiceError("grant_not_found", "Doctor Share grant not found.", 404)

        now = utc_now()
        self._repo.revoke_grant(grant_id, now)
        self._record_audit(
            admin=admin,
            action_type="DOCTOR_GRANT_EMERGENCY_REVOKED",
            target_id=grant_id,
            summary=f"Emergency-revoked Doctor Share grant {grant_id}",
            ip_address=ip_address,
            reason=body.reason,
            details={"grant_id": grant_id, "profile_id": grant.get("profile_id")},
        )
        return RevokeGrantResponse(
            status="revoked", grant_id=grant_id, revoked_at=str(to_iso_utc(now))
        )

    # --- Broadcasts & Platform Config ---
    def dispatch_broadcast(
        self, body: BroadcastRequest, admin: dict[str, Any], ip_address: str
    ) -> BroadcastResponse:
        """Fan out an in-app notification broadcast to the target user group."""
        role_filter: str | None = None
        if body.audience == BroadcastAudience.PATIENTS:
            role_filter = UserRole.PATIENT.value
        elif body.audience == BroadcastAudience.LAB_ADMINS:
            role_filter = UserRole.LAB_ADMIN.value

        recipient_ids = self._repo.list_active_user_ids(role=role_filter)
        now = utc_now()
        docs = [
            {
                "_id": f"notif_{uuid4().hex[:12]}",
                "user_id": uid,
                "icon_type": body.severity.value,
                "title": body.title,
                "subtitle": body.message,
                "related_entity_type": "system_broadcast",
                "related_entity_id": None,
                "is_read": False,
                "read_at": None,
                "created_at": now,
            }
            for uid in recipient_ids
        ]
        self._repo.insert_notifications(docs)
        self._record_audit(
            admin=admin,
            action_type="SYSTEM_BROADCAST_SENT",
            target_id="system_broadcast",
            summary=f"Broadcast '{body.title}' dispatched to {len(recipient_ids)} users",
            ip_address=ip_address,
            details={
                "audience": body.audience.value,
                "recipient_count": len(recipient_ids),
                "title": body.title,
            },
        )
        return BroadcastResponse(
            status="dispatched",
            recipient_count=len(recipient_ids),
            created_at=str(to_iso_utc(now)),
        )

    def save_platform_config(
        self, body: PlatformConfigRequest, admin: dict[str, Any], ip_address: str
    ) -> dict[str, Any]:
        """Save validated platform operational configuration and record an audit log."""
        now = utc_now()
        config_data = body.model_dump(exclude={"reason"})
        config_data["ocr_clarity_strictness"] = body.ocr_clarity_strictness.value
        config_data["updated_at"] = now
        saved = self._repo.save_platform_config(config_data)
        self._record_audit(
            admin=admin,
            action_type="PLATFORM_CONFIG_UPDATED",
            target_id="platform_config",
            summary="Updated platform operational configuration",
            ip_address=ip_address,
            reason=body.reason,
            details=serialize_doc(config_data) or {},
        )
        return saved


def get_admin_service(
    repo: AdminRepository = Depends(get_admin_repository),
    settings: Settings = Depends(get_settings),
) -> AdminService:
    """FastAPI dependency provider for AdminService."""
    return AdminService(repo=repo, settings=settings)
