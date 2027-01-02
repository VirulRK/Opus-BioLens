"""MongoDB repository for BioLens Auth (users & self profiles).

Follows the shared Router -> Service -> Repository pattern so route handlers
and auth services never construct raw PyMongo queries directly.
"""

from __future__ import annotations

from typing import Any

from pymongo import ASCENDING, MongoClient

from app.config import Settings, get_settings
from app.db import serialize_doc
from app.errors import AdminServiceError


class AuthRepository:
    """Data-access layer for user accounts and self health profiles."""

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

    def ensure_indexes(self) -> None:
        """Ensure unique constraints on users.email and users.username."""
        self._col("users").create_index(
            [("email", ASCENDING)], unique=True, name="idx_users_email"
        )
        self._col("users").create_index(
            [("username", ASCENDING)], unique=True, name="idx_users_username"
        )

    def find_user_for_login(self, identifier: str) -> dict[str, Any] | None:
        """Find a user record (including password_hash) by lowercase email or username."""
        return self._col("users").find_one(
            {"$or": [{"email": identifier}, {"username": identifier}]}
        )

    def find_user_by_email(self, email: str) -> dict[str, Any] | None:
        """Return a user metadata record matching an email address (no password_hash)."""
        return serialize_doc(self._col("users").find_one({"email": email}, {"password_hash": 0}))

    def find_user_by_username(self, username: str) -> dict[str, Any] | None:
        """Return a user metadata record matching a username (no password_hash)."""
        return serialize_doc(
            self._col("users").find_one({"username": username}, {"password_hash": 0})
        )

    def find_user_by_id(self, user_id: str) -> dict[str, Any] | None:
        """Return a safe user metadata record by ID (excluding password_hash)."""
        return serialize_doc(self._col("users").find_one({"_id": user_id}, {"password_hash": 0}))

    def insert_user(self, doc: dict[str, Any]) -> dict[str, Any]:
        """Insert a new user document and return the safe serialized view."""
        self._col("users").insert_one(doc)
        safe = {k: v for k, v in doc.items() if k != "password_hash"}
        return serialize_doc(safe) or {}

    def delete_user(self, user_id: str) -> None:
        """Remove a user document (used as compensation if self-profile creation fails)."""
        self._col("users").delete_one({"_id": user_id})

    def update_user_fields(self, user_id: str, fields: dict[str, Any]) -> dict[str, Any] | None:
        """Apply partial field updates to a user document."""
        self._col("users").update_one({"_id": user_id}, {"$set": fields})
        return self.find_user_by_id(user_id)

    def find_profile_by_id(self, profile_id: str) -> dict[str, Any] | None:
        """Return a health profile document by ID."""
        return serialize_doc(self._col("profiles").find_one({"_id": profile_id}))

    def insert_profile(self, doc: dict[str, Any]) -> dict[str, Any]:
        """Insert a newly created self health profile document."""
        self._col("profiles").insert_one(doc)
        return serialize_doc(doc) or {}


_default_auth_repo: AuthRepository | None = None


def get_auth_repository() -> AuthRepository:
    """FastAPI dependency provider for AuthRepository (overridable in unit tests)."""
    global _default_auth_repo
    if _default_auth_repo is None:
        _default_auth_repo = AuthRepository(get_settings())
    return _default_auth_repo
