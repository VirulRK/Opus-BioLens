"""MongoDB Atlas repository layer for BioLens System Admin Service."""
from __future__ import annotations

from datetime import datetime, timezone
from typing import Any
from uuid import uuid4

from pymongo import DESCENDING, MongoClient

from app.config import settings


def utc_now() -> str:
    return datetime.now(timezone.utc).isoformat().replace("+00:00", "Z")


class AdminDatabase:
    def __init__(self) -> None:
        self._client: MongoClient | None = None
        self._db: Any = None
        if settings.mongo_uri:
            self._client = MongoClient(settings.mongo_uri, serverSelectionTimeoutMS=5000)
            self._db = self._client[settings.mongo_db_name]

    @property
    def connected(self) -> bool:
        return self._db is not None

    def col(self, name: str) -> Any:
        if self._db is None:
            raise RuntimeError("MongoDB is not configured. Set MONGO_URI in .env.")
        return self._db[name]

    def write_admin_audit(
        self,
        *,
        admin_id: str,
        admin_label: str,
        event_type: str,
        target_id: str,
        summary: str,
        ip_address: str = "0.0.0.0",
        reason: str | None = None,
        metadata: dict[str, Any] | None = None,
    ) -> dict[str, Any]:
        doc = {
            "_id": f"audit_{uuid4().hex[:10]}",
            "event_category": "ADMIN_ACTION",
            "action_type": event_type,
            "actor_user_id": admin_id,
            "actor_label": admin_label,
            "target_id": target_id,
            "summary": summary,
            "reason": reason,
            "actor_metadata": {"ip_address": ip_address, "user_agent": "BioLens-AdminWeb/1.0"},
            "details": metadata or {},
            "timestamp": utc_now(),
        }
        if self.connected:
            self.col("audit_logs").insert_one(doc)
        return doc

    def list_audit_logs(self, category: str | None = None, limit: int = 200) -> list[dict[str, Any]]:
        query: dict[str, Any] = {}
        if category and category != "ALL":
            query["$or"] = [{"event_category": category}, {"category": category}]
        return list(self.col("audit_logs").find(query).sort("timestamp", DESCENDING).limit(limit))


admin_db = AdminDatabase()
