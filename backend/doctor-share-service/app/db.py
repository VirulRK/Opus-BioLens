"""MongoDB Atlas manager with an in-memory adapter for unit tests and MONGO_URI='' fallback."""
from __future__ import annotations

import copy
import logging
from datetime import datetime, timezone
from typing import Any

from pymongo import ASCENDING, DESCENDING, MongoClient
from pymongo.errors import DuplicateKeyError, OperationFailure

from app.config import settings
from app.constants import (
    COL_AUDIT_LOGS,
    COL_GRANTS,
    COL_NOTIFICATIONS,
    COL_PROFILE_ACCESS,
    COL_PROFILES,
    COL_REPORTS,
    COL_USERS,
    IDX_AUDIT_GRANT,
    IDX_AUDIT_PROFILE_TIME,
    IDX_GRANTS_PROFILE_ACTIVE,
    IDX_GRANTS_TOKEN_HASH,
    IDX_NOTIFICATIONS_USER_READ,
    AccessRole,
    DbBackend,
)

logger = logging.getLogger(__name__)


def utc_now() -> datetime:
    """Return the current timezone-aware UTC datetime."""
    return datetime.now(timezone.utc)


def format_utc(dt: datetime) -> str:
    """Format a datetime as a UTC ISO-8601 string with trailing Z."""
    return dt.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


def utc_now_iso() -> str:
    """Return the current UTC timestamp as an ISO-8601 string."""
    return format_utc(utc_now())


def parse_utc(value: str | datetime) -> datetime:
    """Parse an ISO-8601 timestamp string or datetime into a timezone-aware UTC datetime."""
    if isinstance(value, datetime):
        return value if value.tzinfo else value.replace(tzinfo=timezone.utc)
    normalized = value.strip()
    if normalized.endswith("Z"):
        normalized = normalized[:-1] + "+00:00"
    parsed = datetime.fromisoformat(normalized)
    return parsed if parsed.tzinfo else parsed.replace(tzinfo=timezone.utc)


def _get_nested(doc: dict[str, Any], dotted_key: str) -> tuple[bool, Any]:
    cur: Any = doc
    for part in dotted_key.split("."):
        if not isinstance(cur, dict) or part not in cur:
            return False, None
        cur = cur[part]
    return True, cur


def _set_nested(doc: dict[str, Any], dotted_key: str, value: Any) -> None:
    parts = dotted_key.split(".")
    cur = doc
    for part in parts[:-1]:
        nxt = cur.get(part)
        if not isinstance(nxt, dict):
            nxt = {}
            cur[part] = nxt
        cur = nxt
    cur[parts[-1]] = value


def _unset_nested(doc: dict[str, Any], dotted_key: str) -> None:
    parts = dotted_key.split(".")
    cur = doc
    for part in parts[:-1]:
        nxt = cur.get(part)
        if not isinstance(nxt, dict):
            return
        cur = nxt
    cur.pop(parts[-1], None)


def _matches_filter(doc: dict[str, Any], query: dict[str, Any]) -> bool:
    for key, condition in query.items():
        if key == "$or":
            if not any(_matches_filter(doc, sub) for sub in condition):
                return False
            continue
        exists, val = _get_nested(doc, key)
        if isinstance(condition, dict):
            for op, expected in condition.items():
                if op == "$in":
                    if not exists or val not in expected:
                        return False
                elif op == "$ne":
                    if exists and val == expected:
                        return False
                elif op == "$lte":
                    if not exists or val is None or val > expected:
                        return False
                elif op == "$gte":
                    if not exists or val is None or val < expected:
                        return False
                elif op == "$gt":
                    if not exists or val is None or val <= expected:
                        return False
                elif op == "$lt":
                    if not exists or val is None or val >= expected:
                        return False
                else:
                    raise ValueError(f"Unsupported query operator: {op}")
        elif condition is None:
            if exists and val is not None:
                return False
        else:
            if not exists or val != condition:
                return False
    return True


def _apply_projection(doc: dict[str, Any], projection: dict[str, int] | None) -> dict[str, Any]:
    copied = copy.deepcopy(doc)
    if not projection:
        return copied
    include_keys = {k for k, v in projection.items() if v and k != "_id"}
    exclude_keys = {k for k, v in projection.items() if not v}
    if include_keys:
        out: dict[str, Any] = {}
        if projection.get("_id", 1) and "_id" in copied:
            out["_id"] = copied["_id"]
        for key in include_keys:
            exists, val = _get_nested(copied, key)
            if exists:
                _set_nested(out, key, val)
        return out
    for key in exclude_keys:
        _unset_nested(copied, key)
    return copied


def _apply_update(doc: dict[str, Any], update: dict[str, Any]) -> None:
    if "$set" in update:
        for key, value in update["$set"].items():
            _set_nested(doc, key, copy.deepcopy(value))
    if "$unset" in update:
        for key in update["$unset"]:
            _unset_nested(doc, key)
    if "$inc" in update:
        for key, delta in update["$inc"].items():
            exists, current = _get_nested(doc, key)
            base = current if exists and isinstance(current, (int, float)) else 0
            _set_nested(doc, key, base + delta)


class _UpdateResult:
    def __init__(self, matched_count: int, modified_count: int) -> None:
        self.matched_count = matched_count
        self.modified_count = modified_count


class _InMemoryCursor:
    def __init__(self, docs: list[dict[str, Any]]) -> None:
        self._docs = docs

    def sort(self, key_or_list: str | list[tuple[str, int]], direction: int = ASCENDING) -> _InMemoryCursor:
        pairs = [(key_or_list, direction)] if isinstance(key_or_list, str) else list(key_or_list)
        for field, order in reversed(pairs):
            reverse = order == DESCENDING
            self._docs.sort(
                key=lambda d: (
                    _get_nested(d, field)[1] is None,
                    str(_get_nested(d, field)[1] or ""),
                ),
                reverse=reverse,
            )
        return self

    def limit(self, count: int) -> _InMemoryCursor:
        if count > 0:
            self._docs = self._docs[:count]
        return self

    def __iter__(self):
        return iter(self._docs)


class InMemoryCollection:
    """Minimal PyMongo-compatible in-memory collection with unique index enforcement."""

    def __init__(self, name: str) -> None:
        self.name = name
        self._docs: list[dict[str, Any]] = []
        self.indexes: dict[str, dict[str, Any]] = {}

    def create_index(self, keys: list[tuple[str, Any]], **kwargs: Any) -> str:
        name = kwargs.get("name") or "_".join(f"{k}_{v}" for k, v in keys)
        self.indexes[name] = {"keys": list(keys), **kwargs}
        return name

    def index_information(self) -> dict[str, Any]:
        return copy.deepcopy(self.indexes)

    def _check_unique(self, candidate: dict[str, Any], exclude_id: Any = None) -> None:
        for meta in self.indexes.values():
            if not meta.get("unique"):
                continue
            key_fields = [k for k, _ in meta["keys"]]
            cand_vals = tuple(_get_nested(candidate, k)[1] for k in key_fields)
            for existing in self._docs:
                if exclude_id is not None and existing.get("_id") == exclude_id:
                    continue
                if tuple(_get_nested(existing, k)[1] for k in key_fields) == cand_vals:
                    raise DuplicateKeyError(f"Duplicate key on unique index {key_fields}")

    def insert_one(self, doc: dict[str, Any]) -> Any:
        stored = copy.deepcopy(doc)
        if "_id" in stored and any(d.get("_id") == stored["_id"] for d in self._docs):
            raise DuplicateKeyError(f"Duplicate _id: {stored['_id']}")
        self._check_unique(stored)
        self._docs.append(stored)
        return stored.get("_id")

    def find_one(
        self,
        query: dict[str, Any],
        projection: dict[str, int] | None = None,
    ) -> dict[str, Any] | None:
        for doc in self._docs:
            if _matches_filter(doc, query):
                return _apply_projection(doc, projection)
        return None

    def find(
        self,
        query: dict[str, Any] | None = None,
        projection: dict[str, int] | None = None,
    ) -> _InMemoryCursor:
        flt = query or {}
        matched = [_apply_projection(doc, projection) for doc in self._docs if _matches_filter(doc, flt)]
        return _InMemoryCursor(matched)

    def update_one(self, query: dict[str, Any], update: dict[str, Any], upsert: bool = False) -> _UpdateResult:
        for doc in self._docs:
            if _matches_filter(doc, query):
                staged = copy.deepcopy(doc)
                _apply_update(staged, update)
                self._check_unique(staged, exclude_id=doc.get("_id"))
                doc.clear()
                doc.update(staged)
                return _UpdateResult(1, 1)
        if upsert:
            new_doc = {k: v for k, v in query.items() if not k.startswith("$") and not isinstance(v, dict)}
            _apply_update(new_doc, update)
            self.insert_one(new_doc)
            return _UpdateResult(0, 1)
        return _UpdateResult(0, 0)

    def update_many(self, query: dict[str, Any], update: dict[str, Any]) -> _UpdateResult:
        matched = 0
        for doc in self._docs:
            if _matches_filter(doc, query):
                _apply_update(doc, update)
                matched += 1
        return _UpdateResult(matched, matched)

    def count_documents(self, query: dict[str, Any] | None = None) -> int:
        flt = query or {}
        return sum(1 for doc in self._docs if _matches_filter(doc, flt))


class DatabaseManager:
    """Unified MongoDB / in-memory repository adapter for Doctor Share Service."""

    def __init__(self, mongo_uri: str | None = None, db_name: str | None = None) -> None:
        uri = settings.mongo_uri if mongo_uri is None else mongo_uri.strip()
        self.db_name = settings.mongo_db_name if db_name is None else db_name
        self._client: MongoClient | None = None
        self._mongo_db: Any = None
        self._memory_collections: dict[str, InMemoryCollection] = {}

        if uri:
            self._client = MongoClient(uri, serverSelectionTimeoutMS=5000)
            self._mongo_db = self._client[self.db_name]
            self.backend = DbBackend.MONGODB
        else:
            self.backend = DbBackend.MEMORY

        self.ensure_indexes()

    @property
    def backend_name(self) -> str:
        return self.backend.value

    def col(self, name: str) -> Any:
        if self._mongo_db is not None:
            return self._mongo_db[name]
        if name not in self._memory_collections:
            self._memory_collections[name] = InMemoryCollection(name)
        return self._memory_collections[name]

    @staticmethod
    def _ensure_index_safe(collection: Any, keys: list[tuple[str, Any]], **kwargs: Any) -> None:
        """Create an index without crashing or dropping conflicting pre-existing Atlas indexes."""
        name = kwargs.get("name")
        try:
            existing = collection.index_information() if hasattr(collection, "index_information") else {}
        except Exception as exc:
            logger.warning("Could not inspect existing indexes on %s: %s", getattr(collection, "name", "?"), exc)
            existing = {}

        if name and name in existing:
            meta = existing[name]
            existing_keys = list(meta.get("key", meta.get("keys", [])))
            want_unique = bool(kwargs.get("unique", False))
            has_unique = bool(meta.get("unique", False))
            if existing_keys != list(keys) or has_unique != want_unique:
                logger.warning(
                    "Index %s already exists with keys=%s unique=%s (desired keys=%s unique=%s); skipping.",
                    name,
                    existing_keys,
                    has_unique,
                    list(keys),
                    want_unique,
                )
            return

        try:
            collection.create_index(keys, **kwargs)
        except OperationFailure as exc:
            logger.warning(
                "Skipping index %s on %s due to OperationFailure: %s",
                name or keys,
                getattr(collection, "name", "?"),
                exc,
            )

    def ensure_indexes(self) -> None:
        """Idempotently create required indexes. Strictly NO TTL index on temporary_access_grants."""
        grants = self.col(COL_GRANTS)
        self._ensure_index_safe(
            grants,
            [("access_token_hash", ASCENDING)],
            unique=True,
            name=IDX_GRANTS_TOKEN_HASH,
        )
        self._ensure_index_safe(
            grants,
            [("profile_id", ASCENDING), ("is_revoked", ASCENDING), ("expires_at", ASCENDING)],
            name=IDX_GRANTS_PROFILE_ACTIVE,
        )

        audits = self.col(COL_AUDIT_LOGS)
        self._ensure_index_safe(
            audits,
            [("profile_id", ASCENDING), ("timestamp", DESCENDING)],
            name=IDX_AUDIT_PROFILE_TIME,
        )
        self._ensure_index_safe(
            audits,
            [("grant_id", ASCENDING), ("timestamp", DESCENDING)],
            name=IDX_AUDIT_GRANT,
        )

        notifications = self.col(COL_NOTIFICATIONS)
        self._ensure_index_safe(
            notifications,
            [("user_id", ASCENDING), ("is_read", ASCENDING), ("created_at", DESCENDING)],
            name=IDX_NOTIFICATIONS_USER_READ,
        )

    def seed_dev_data(self) -> None:
        """Seed minimal dev records into an empty in-memory DB for local testing."""
        if self.backend != DbBackend.MEMORY:
            return
        if self.col(COL_USERS).count_documents({}) > 0:
            return

        now_iso = utc_now_iso()
        self.col(COL_USERS).insert_one(
            {
                "_id": settings.dev_user_id,
                "full_name": "Nimal Perera",
                "role": "patient",
                "status": "active",
                "created_at": now_iso,
            }
        )
        self.col(COL_PROFILES).insert_one(
            {
                "_id": settings.dev_profile_id,
                "user_id": settings.dev_user_id,
                "full_name": "Nimal Perera",
                "gender": "Male",
                "age_bracket": "30-39",
                "blood_type": "O+",
                "weight_kg": 68,
                "created_at": now_iso,
            }
        )
        self.col(COL_REPORTS).insert_one(
            {
                "_id": "rep_sample_001",
                "profile_id": settings.dev_profile_id,
                "user_id": settings.dev_user_id,
                "report_type": "Full Blood Count (FBC)",
                "lab_origin": {"lab_name": "Asiri Hospital Colombo"},
                "test_date": "2026-03-14",
                "source": "upload",
                "abnormal_count": 1,
                "is_ai_analyzed": True,
                "original_file_name": "fbc_report.pdf",
                "original_file_size_bytes": 124580,
                "original_file_ext": ".pdf",
                "created_at": now_iso,
                "deleted_at": None,
                "biomarkers": [
                    {
                        "name": "Hemoglobin",
                        "raw_name": "Hb",
                        "value_numeric": 13.5,
                        "value_raw": "13.5",
                        "unit": "g/dL",
                        "ref_min": 13.0,
                        "ref_max": 17.5,
                        "reference_range": "13.0 - 17.5",
                        "status": "normal",
                    },
                    {
                        "name": "Fasting Blood Glucose",
                        "raw_name": "FBS",
                        "value_numeric": 124.0,
                        "value_raw": "124",
                        "unit": "mg/dL",
                        "ref_min": 70.0,
                        "ref_max": 99.0,
                        "reference_range": "70 - 99",
                        "status": "high",
                    },
                ],
                "analysis": {"summary": "AI summary must never leak to doctor portal."},
                "snapshot": {"raw_text": "OCR snapshot must never leak to doctor portal."},
            }
        )

        second_user_id = "user_sample_002"
        second_profile_id = "prof_sample_002"
        self.col(COL_USERS).insert_one(
            {
                "_id": second_user_id,
                "full_name": "Kavindi Silva",
                "role": "patient",
                "status": "active",
                "created_at": now_iso,
            }
        )
        self.col(COL_PROFILES).insert_one(
            {
                "_id": second_profile_id,
                "user_id": second_user_id,
                "full_name": "Kavindi Silva",
                "gender": "Female",
                "age_bracket": "20-29",
                "blood_type": "A+",
                "weight_kg": 56,
                "created_at": now_iso,
            }
        )
        self.col(COL_PROFILE_ACCESS).insert_one(
            {
                "_id": "pa_sample_002",
                "profile_id": second_profile_id,
                "grantee_user_id": settings.dev_user_id,
                "role": AccessRole.PRIVILEGED.value,
                "status": "active",
                "created_at": now_iso,
            }
        )
        self.col(COL_REPORTS).insert_one(
            {
                "_id": "rep_sample_002",
                "profile_id": second_profile_id,
                "user_id": second_user_id,
                "title": "Lipid & Thyroid Panel",
                "laboratory_name": "Nawaloka Metropolis",
                "test_date": "2026-04-02",
                "source": "lab_direct",
                "abnormal_count": 1,
                "is_ai_analyzed": True,
                "original_file_name": "lipid_thyroid_panel.pdf",
                "original_file_size_bytes": 98420,
                "original_file_ext": ".pdf",
                "created_at": now_iso,
                "deleted_at": None,
                "biomarkers": [
                    {
                        "name": "LDL Cholesterol",
                        "raw_name": "LDL",
                        "value_numeric": 138.0,
                        "value_raw": "138",
                        "unit": "mg/dL",
                        "ref_min": 0.0,
                        "ref_max": 129.0,
                        "reference_range": "0 - 129",
                        "status": "high",
                    },
                    {
                        "name": "TSH",
                        "raw_name": "TSH",
                        "value_numeric": 2.4,
                        "value_raw": "2.4",
                        "unit": "uIU/mL",
                        "ref_min": 0.4,
                        "ref_max": 4.2,
                        "reference_range": "0.4 - 4.2",
                        "status": "normal",
                    },
                ],
                "analysis": {"summary": "AI summary must never leak to doctor portal."},
                "snapshot": {"raw_text": "OCR snapshot must never leak to doctor portal."},
            }
        )

    def ping(self) -> bool:
        if self._client is None:
            return True
        self._client.admin.command("ping")
        return True

    def close(self) -> None:
        if self._client is not None:
            self._client.close()


db = DatabaseManager()
