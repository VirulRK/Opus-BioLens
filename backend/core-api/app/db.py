"""MongoDB repository layer for BioLens System Admin Service.

Encapsulates all PyMongo collection access so route handlers and services never
construct raw database queries directly, and supports easy dependency injection in tests.
"""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

from pymongo import ASCENDING, DESCENDING, MongoClient

from app.config import Settings, get_settings
from app.constants import (
    DEFAULT_AUDIT_LIMIT,
    DEFAULT_LIST_LIMIT,
    DOCTOR_GRANTS_LIMIT,
    LAB_DELIVERIES_LIMIT,
    UserRole,
    UserStatus,
)
from app.errors import AdminServiceError


def utc_now() -> datetime:
    """Return a timezone-aware UTC datetime for native MongoDB BSON Date storage."""
    return datetime.now(timezone.utc)


def to_iso_utc(value: Any) -> Any:
    """Serialize BSON datetime objects cleanly to ISO-8601 UTC strings for JSON."""
    if isinstance(value, datetime):
        dt = value if value.tzinfo else value.replace(tzinfo=timezone.utc)
        return dt.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")
    return value


def serialize_doc(doc: dict[str, Any] | None) -> dict[str, Any] | None:
    """Recursively convert datetime fields in a MongoDB document into ISO strings."""
    if doc is None:
        return None
    out: dict[str, Any] = {}
    for key, val in doc.items():
        if isinstance(val, datetime):
            out[key] = to_iso_utc(val)
        elif isinstance(val, dict):
            out[key] = serialize_doc(val)
        elif isinstance(val, list):
            out[key] = [
                serialize_doc(item) if isinstance(item, dict) else to_iso_utc(item) for item in val
            ]
        else:
            out[key] = val
    return out


class AdminRepository:
    """Data-access repository wrapping MongoDB collections for admin operations."""

    def __init__(self, settings: Settings | None = None, db: Any | None = None) -> None:
        self._settings = settings or get_settings()
        self._client: MongoClient[Any] | None = None
        self._db: Any = db

    @property
    def connected(self) -> bool:
        """Return True if a database instance is attached or MONGO_URI is configured."""
        return self._db is not None or bool(self._settings.mongo_uri)

    def _get_db(self) -> Any:
        """Lazily initialize MongoClient on first use instead of at import time."""
        if self._db is not None:
            return self._db
        if not self._settings.mongo_uri:
            raise AdminServiceError(
                code="database_not_configured",
                message="MongoDB is not configured. Set MONGO_URI in .env.",
                status_code=503,
            )
        self._client = MongoClient(
            self._settings.mongo_uri,
            serverSelectionTimeoutMS=self._settings.mongo_timeout_ms,
        )
        self._db = self._client[self._settings.mongo_db_name]
        return self._db

    def _col(self, name: str) -> Any:
        return self._get_db()[name]

    # --- Users ---
    def find_system_admin_for_login(self, identifier: str) -> dict[str, Any] | None:
        """Find a system_admin user record by lowercase email or username."""
        return self._col("users").find_one(
            {
                "$or": [{"email": identifier}, {"username": identifier}],
                "role": UserRole.SYSTEM_ADMIN.value,
            }
        )

    def find_user_by_id(self, user_id: str) -> dict[str, Any] | None:
        """Find a user document by ID without exposing password_hash."""
        return serialize_doc(self._col("users").find_one({"_id": user_id}, {"password_hash": 0}))

    def list_users(
        self,
        role: str | None = None,
        status: str | None = None,
        limit: int = DEFAULT_LIST_LIMIT,
    ) -> list[dict[str, Any]]:
        """Return user metadata records excluding password hashes."""
        query: dict[str, Any] = {}
        if role:
            query["role"] = role
        if status:
            query["status"] = status
        docs = (
            self._col("users")
            .find(query, {"password_hash": 0})
            .sort("created_at", DESCENDING)
            .limit(limit)
        )
        return [serialize_doc(doc) or {} for doc in docs]

    def count_active_system_admins(self) -> int:
        """Count currently active system_admin accounts for last-admin guardrail."""
        return int(
            self._col("users").count_documents(
                {"role": UserRole.SYSTEM_ADMIN.value, "status": UserStatus.ACTIVE.value}
            )
        )

    def update_user_fields(self, user_id: str, fields: dict[str, Any]) -> dict[str, Any] | None:
        """Apply partial field updates to a user document and return the updated record."""
        self._col("users").update_one({"_id": user_id}, {"$set": fields})
        return self.find_user_by_id(user_id)

    def list_active_user_ids(self, role: str | None = None) -> list[str]:
        """Return IDs of active users matching an optional role filter."""
        query: dict[str, Any] = {"status": UserStatus.ACTIVE.value}
        if role:
            query["role"] = role
        return [str(doc["_id"]) for doc in self._col("users").find(query, {"_id": 1})]

    # --- Labs & Deliveries ---
    def list_labs(self, status: str | None = None) -> list[dict[str, Any]]:
        """List partner laboratories ordered newest first."""
        query: dict[str, Any] = {"status": status} if status else {}
        docs = self._col("labs").find(query).sort("created_at", DESCENDING)
        return [serialize_doc(doc) or {} for doc in docs]

    def find_lab_by_id(self, lab_id: str) -> dict[str, Any] | None:
        """Find a partner laboratory by its ID."""
        return serialize_doc(self._col("labs").find_one({"_id": lab_id}))

    def insert_lab(self, doc: dict[str, Any]) -> dict[str, Any]:
        """Insert a new partner laboratory document."""
        self._col("labs").insert_one(doc)
        return serialize_doc(doc) or {}

    def update_lab_fields(self, lab_id: str, fields: dict[str, Any]) -> dict[str, Any] | None:
        """Update fields on a partner laboratory document."""
        self._col("labs").update_one({"_id": lab_id}, {"$set": fields})
        return self.find_lab_by_id(lab_id)

    def add_lab_admin(
        self, lab_id: str, user_id: str, updated_at: datetime
    ) -> dict[str, Any] | None:
        """Link a user ID into a laboratory's assigned_lab_admin_ids array."""
        self._col("labs").update_one(
            {"_id": lab_id},
            {"$addToSet": {"assigned_lab_admin_ids": user_id}, "$set": {"updated_at": updated_at}},
        )
        return self.find_lab_by_id(lab_id)

    def remove_lab_admin(
        self, lab_id: str, user_id: str, updated_at: datetime
    ) -> dict[str, Any] | None:
        """Unlink a user ID from a laboratory's assigned_lab_admin_ids array."""
        self._col("labs").update_one(
            {"_id": lab_id},
            {"$pull": {"assigned_lab_admin_ids": user_id}, "$set": {"updated_at": updated_at}},
        )
        return self.find_lab_by_id(lab_id)

    def remove_user_from_all_labs(self, user_id: str, updated_at: datetime) -> None:
        """Remove a user ID from every laboratory's assigned_lab_admin_ids array."""
        self._col("labs").update_many(
            {"assigned_lab_admin_ids": user_id},
            {"$pull": {"assigned_lab_admin_ids": user_id}, "$set": {"updated_at": updated_at}},
        )

    def list_lab_deliveries(
        self, lab_id: str, limit: int = LAB_DELIVERIES_LIMIT
    ) -> list[dict[str, Any]]:
        """Return recent lab report delivery records for a partner lab."""
        docs = (
            self._col("lab_deliveries")
            .find({"lab_id": lab_id})
            .sort("created_at", DESCENDING)
            .limit(limit)
        )
        return [serialize_doc(doc) or {} for doc in docs]

    # --- Biomarker Catalog ---
    def list_catalog(self) -> list[dict[str, Any]]:
        """List all canonical biomarkers sorted alphabetically by key."""
        docs = self._col("biomarker_catalog").find({}).sort("canonical_key", ASCENDING)
        return [serialize_doc(doc) or {} for doc in docs]

    def find_catalog_by_key(self, canonical_key: str) -> dict[str, Any] | None:
        """Find a single biomarker catalog entry by canonical_key."""
        return serialize_doc(
            self._col("biomarker_catalog").find_one({"canonical_key": canonical_key})
        )

    def upsert_catalog(self, canonical_key: str, fields: dict[str, Any]) -> dict[str, Any]:
        """Upsert a biomarker entry safely without attempting to mutate MongoDB _id."""
        self._col("biomarker_catalog").update_one(
            {"canonical_key": canonical_key},
            {"$set": fields, "$setOnInsert": {"_id": canonical_key}},
            upsert=True,
        )
        return self.find_catalog_by_key(canonical_key) or {}

    def delete_catalog(self, canonical_key: str) -> bool:
        """Delete a biomarker catalog entry by canonical_key."""
        result = self._col("biomarker_catalog").delete_one({"canonical_key": canonical_key})
        return bool(result.deleted_count)

    # --- Support Tickets & Notifications ---
    def list_tickets(self, limit: int = DEFAULT_LIST_LIMIT) -> list[dict[str, Any]]:
        """List customer support tickets ordered newest first."""
        docs = self._col("support_tickets").find({}).sort("created_at", DESCENDING).limit(limit)
        return [serialize_doc(doc) or {} for doc in docs]

    def find_ticket_by_id(self, ticket_id: str) -> dict[str, Any] | None:
        """Find a support ticket by ID."""
        return serialize_doc(self._col("support_tickets").find_one({"_id": ticket_id}))

    def update_ticket_fields(self, ticket_id: str, fields: dict[str, Any]) -> dict[str, Any] | None:
        """Update a support ticket with an admin reply and resolution metadata."""
        self._col("support_tickets").update_one({"_id": ticket_id}, {"$set": fields})
        return self.find_ticket_by_id(ticket_id)

    def insert_notifications(self, docs: list[dict[str, Any]]) -> None:
        """Insert one or more in-app notifications."""
        if docs:
            self._col("notifications").insert_many(docs)

    # --- Audit Logs & Doctor Grants ---
    def insert_audit_log(self, doc: dict[str, Any]) -> dict[str, Any]:
        """Append an immutable entry to the permanent audit_logs collection."""
        self._col("audit_logs").insert_one(doc)
        return serialize_doc(doc) or {}

    def list_audit_logs(
        self, category: str | None = None, limit: int = DEFAULT_AUDIT_LIMIT
    ) -> list[dict[str, Any]]:
        """List audit log records filtered by optional event category."""
        query: dict[str, Any] = {}
        if category and category != "ALL":
            query["$or"] = [{"event_category": category}, {"category": category}]
        docs = self._col("audit_logs").find(query).sort("timestamp", DESCENDING).limit(limit)
        return [serialize_doc(doc) or {} for doc in docs]

    def list_doctor_grants(self, limit: int = DOCTOR_GRANTS_LIMIT) -> list[dict[str, Any]]:
        """Return Doctor Share access grant metadata excluding raw otp_hash."""
        docs = (
            self._col("temporary_access_grants")
            .find({}, {"otp_hash": 0})
            .sort("created_at", DESCENDING)
            .limit(limit)
        )
        return [serialize_doc(doc) or {} for doc in docs]

    def find_grant_by_id(self, grant_id: str) -> dict[str, Any] | None:
        """Find a Doctor Share grant by ID."""
        return serialize_doc(
            self._col("temporary_access_grants").find_one({"_id": grant_id}, {"otp_hash": 0})
        )

    def revoke_grant(self, grant_id: str, revoked_at: datetime) -> None:
        """Mark a Doctor Share grant as emergency-revoked by an administrator."""
        self._col("temporary_access_grants").update_one(
            {"_id": grant_id},
            {"$set": {"is_revoked": True, "revoked_at": revoked_at, "revoked_by_admin": True}},
        )

    # --- Overview & Platform Config ---
    def get_overview_counts(self) -> dict[str, int]:
        """Aggregate document counts across collections for the overview dashboard."""
        return {
            "users_total": int(self._col("users").count_documents({})),
            "users_active": int(
                self._col("users").count_documents({"status": UserStatus.ACTIVE.value})
            ),
            "labs_verified": int(self._col("labs").count_documents({"status": "verified"})),
            "labs_pending": int(self._col("labs").count_documents({"status": "pending"})),
            "tickets_open": int(
                self._col("support_tickets").count_documents({"is_resolved": False})
            ),
            "catalog_count": int(self._col("biomarker_catalog").count_documents({})),
            "grants_active": int(
                self._col("temporary_access_grants").count_documents({"is_revoked": False})
            ),
            "reports_total": int(self._col("reports").count_documents({"deleted_at": None})),
            "lab_deliveries_total": int(self._col("lab_deliveries").count_documents({})),
        }

    def save_platform_config(self, config_doc: dict[str, Any]) -> dict[str, Any]:
        """Persist the singleton platform_config document in MongoDB."""
        self._col("platform_config").update_one(
            {"_id": "global"},
            {"$set": config_doc, "$setOnInsert": {"_id": "global"}},
            upsert=True,
        )
        return serialize_doc(self._col("platform_config").find_one({"_id": "global"})) or {}


_default_repo: AdminRepository | None = None


def get_admin_repository() -> AdminRepository:
    """FastAPI dependency provider for AdminRepository (overridable in unit tests)."""
    global _default_repo
    if _default_repo is None:
        _default_repo = AdminRepository(get_settings())
    return _default_repo
