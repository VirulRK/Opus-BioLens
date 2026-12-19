"""Database layer connecting to your existing MongoDB (with persistent local JSON store in DEV_MODE)."""
from __future__ import annotations

import json
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from uuid import uuid4

from app.config import settings

try:
    from pymongo import MongoClient

    PYMONGO_AVAILABLE = True
except ImportError:
    PYMONGO_AVAILABLE = False

LOCAL_STORE_PATH = Path(__file__).resolve().parents[1] / ".local_cache" / "saved_reports.json"


class ReportRepository:
    def __init__(self) -> None:
        self._mem: dict[str, dict[str, Any]] = {}
        self._col: Any = None
        if settings.mongo_uri and PYMONGO_AVAILABLE:
            client = MongoClient(settings.mongo_uri, serverSelectionTimeoutMS=5000)
            self._col = client[settings.mongo_db_name]["reports"]
            self._ensure_indexes()
        else:
            self._load_local()

    def _ensure_indexes(self) -> None:
        if self._col is None:
            return
        try:
            self._col.create_index([("user_id", 1), ("created_at", -1)], name="idx_user_created")
            self._col.create_index([("user_id", 1), ("report_hash", 1)], name="idx_user_hash")
            self._col.create_index([("user_id", 1), ("test_date", 1)], name="idx_user_test_date")
        except Exception:
            pass

    def _load_local(self) -> None:
        if LOCAL_STORE_PATH.exists():
            try:
                data = json.loads(LOCAL_STORE_PATH.read_text(encoding="utf-8"))
                if isinstance(data, dict):
                    self._mem = data
            except Exception:
                self._mem = {}

    def _flush_local(self) -> None:
        if self._col is not None:
            return
        try:
            LOCAL_STORE_PATH.parent.mkdir(parents=True, exist_ok=True)
            tmp_path = LOCAL_STORE_PATH.with_suffix(".tmp")
            tmp_path.write_text(json.dumps(self._mem), encoding="utf-8")
            tmp_path.replace(LOCAL_STORE_PATH)
        except Exception:
            pass

    @property
    def backend_name(self) -> str:
        return "mongodb" if self._col is not None else "local_json_dev"

    def get_by_hash(self, user_id: str, report_hash: str) -> dict[str, Any] | None:
        if self._col is not None:
            doc = self._col.find_one({"user_id": user_id, "report_hash": report_hash})
            if doc:
                doc.pop("_id", None)
            return doc
        for r in self._mem.values():
            if r.get("user_id") == user_id and r.get("report_hash") == report_hash:
                return r
        return None

    def has_hash(self, user_id: str, report_hash: str) -> bool:
        return self.get_by_hash(user_id, report_hash) is not None

    def save(self, user_id: str, doc: dict[str, Any]) -> dict[str, Any]:
        record = {
            **doc,
            "id": str(uuid4()),
            "user_id": user_id,
            "analysis": None,
            "created_at": datetime.now(timezone.utc).isoformat(),
        }
        if self._col is not None:
            self._col.insert_one({**record, "_id": record["id"]})
        else:
            self._mem[record["id"]] = record
            self._flush_local()
        return record

    def get(self, user_id: str, report_id: str) -> dict[str, Any] | None:
        if self._col is not None:
            doc = self._col.find_one({"_id": report_id, "user_id": user_id})
            if doc:
                doc.pop("_id", None)
            return doc
        rec = self._mem.get(report_id)
        return rec if rec and rec["user_id"] == user_id else None

    def list_for_user(self, user_id: str) -> list[dict[str, Any]]:
        if self._col is not None:
            docs = list(self._col.find({"user_id": user_id}).sort("created_at", -1))
            for d in docs:
                d.pop("_id", None)
            return docs
        return sorted(
            [r for r in self._mem.values() if r["user_id"] == user_id],
            key=lambda x: x["created_at"],
            reverse=True,
        )

    def save_analysis(self, user_id: str, report_id: str, analysis: dict[str, Any]) -> None:
        if self._col is not None:
            self._col.update_one({"_id": report_id, "user_id": user_id}, {"$set": {"analysis": analysis}})
        elif report_id in self._mem and self._mem[report_id]["user_id"] == user_id:
            self._mem[report_id]["analysis"] = analysis
            self._flush_local()

    def delete(self, user_id: str, report_id: str) -> bool:
        if self._col is not None:
            res = self._col.delete_one({"_id": report_id, "user_id": user_id})
            return res.deleted_count > 0
        rec = self._mem.get(report_id)
        if rec and rec["user_id"] == user_id:
            del self._mem[report_id]
            self._flush_local()
            return True
        return False

    def delete_all(self, user_id: str) -> int:
        if self._col is not None:
            res = self._col.delete_many({"user_id": user_id})
            return int(res.deleted_count)
        keys = [k for k, v in self._mem.items() if v["user_id"] == user_id]
        for k in keys:
            del self._mem[k]
        if keys:
            self._flush_local()
        return len(keys)


repo = ReportRepository()
