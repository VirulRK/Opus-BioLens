"""MongoDB repository for BioLens AI Health Chat (chat_sessions & PII-free reports).

Explicitly projects only non-PII biomarker fields from `reports` so patient
identifiers never leave the database repository layer toward an LLM provider.
"""

from __future__ import annotations

from datetime import datetime
from typing import Any

from pymongo import DESCENDING, MongoClient

from app.config import Settings, get_settings
from app.db import serialize_doc
from app.errors import AdminServiceError

DEFAULT_CHAT_SESSIONS_LIMIT = 50
DEFAULT_GROUNDED_REPORTS_LIMIT = 5

# Strictly PII-free projection for LLM grounding (never includes user_id, blobs, names, NICs).
PII_FREE_REPORT_PROJECTION: dict[str, int] = {
    "_id": 1,
    "title": 1,
    "report_type": 1,
    "test_date": 1,
    "patient_context": 1,
    "biomarkers": 1,
    "analysis.summary": 1,
    "analysis.summary_bullets": 1,
    "analysis.urgency": 1,
}


class ChatRepository:
    """Data-access layer for AI Health Chat sessions and PII-free report grounding."""

    def __init__(self, settings: Settings | None = None, db: Any | None = None) -> None:
        self._settings = settings or get_settings()
        self._client: MongoClient[Any] | None = None
        self._db: Any = db

    def _get_db(self) -> Any:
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

    def find_profile_by_id(self, profile_id: str) -> dict[str, Any] | None:
        """Fetch a health profile document by ID for authorization checks."""
        return serialize_doc(self._col("profiles").find_one({"_id": profile_id}))

    def has_active_profile_access(self, profile_id: str, user_id: str) -> bool:
        """Return True if user_id has an active caregiver grant for profile_id."""
        grant = self._col("profile_access").find_one(
            {"profile_id": profile_id, "grantee_user_id": user_id, "status": "active"},
            {"_id": 1},
        )
        return grant is not None

    def list_pii_free_reports(
        self,
        profile_id: str,
        report_ids: list[str] | None = None,
        limit: int = DEFAULT_GROUNDED_REPORTS_LIMIT,
    ) -> list[dict[str, Any]]:
        """Load non-deleted, strictly PII-free lab reports for LLM grounding."""
        query: dict[str, Any] = {"profile_id": profile_id, "deleted_at": None}
        if report_ids:
            query["_id"] = {"$in": report_ids}
        docs = (
            self._col("reports")
            .find(query, PII_FREE_REPORT_PROJECTION)
            .sort("test_date", DESCENDING)
            .limit(limit)
        )
        return [serialize_doc(doc) or {} for doc in docs]

    def find_session_by_id(self, session_id: str) -> dict[str, Any] | None:
        """Fetch a chat session document by ID."""
        return serialize_doc(self._col("chat_sessions").find_one({"_id": session_id}))

    def list_sessions_by_profile(
        self, profile_id: str, limit: int = DEFAULT_CHAT_SESSIONS_LIMIT
    ) -> list[dict[str, Any]]:
        """List chat sessions for a profile ordered most recently updated first."""
        docs = (
            self._col("chat_sessions")
            .find({"profile_id": profile_id})
            .sort("updated_at", DESCENDING)
            .limit(limit)
        )
        return [serialize_doc(doc) or {} for doc in docs]

    def insert_session(self, doc: dict[str, Any]) -> dict[str, Any]:
        """Persist a new chat_sessions document."""
        self._col("chat_sessions").insert_one(doc)
        return serialize_doc(doc) or {}

    def append_messages(
        self,
        session_id: str,
        new_messages: list[dict[str, Any]],
        *,
        linked_report_ids: list[str],
        safety_flagged: bool,
        updated_at: datetime,
    ) -> dict[str, Any] | None:
        """Append a user/assistant turn onto an existing chat session."""
        update_doc: dict[str, Any] = {
            "$push": {"messages": {"$each": new_messages}},
            "$set": {"updated_at": updated_at},
        }
        if linked_report_ids:
            update_doc["$addToSet"] = {"linked_report_ids": {"$each": linked_report_ids}}
        if safety_flagged:
            update_doc["$set"]["safety_flagged"] = True
        self._col("chat_sessions").update_one({"_id": session_id}, update_doc)
        return self.find_session_by_id(session_id)


_default_chat_repo: ChatRepository | None = None


def get_chat_repository() -> ChatRepository:
    """FastAPI dependency provider for ChatRepository (overridable in unit tests)."""
    global _default_chat_repo
    if _default_chat_repo is None:
        _default_chat_repo = ChatRepository(get_settings())
    return _default_chat_repo
