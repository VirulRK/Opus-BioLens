"""MongoDB Atlas repository for BioLens (`reports`, `biomarker_observations`, `biomarker_catalog`)
with native BSON ObjectId, BSON datetime timestamps, exact init_db.py index names,
soft-delete cascading, lazy thread-safe connection, and local in-memory/JSON dev fallback."""
from __future__ import annotations

import json
import logging
import threading
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from app.config import settings
from app.services.catalog import DEFAULT_BIOMARKER_CATALOG

logger = logging.getLogger(__name__)

try:
    from bson import ObjectId
    from pymongo import ASCENDING, DESCENDING, MongoClient

    PYMONGO_AVAILABLE = True
except ImportError:
    PYMONGO_AVAILABLE = False
    ObjectId = None  # type: ignore[assignment,misc]
    ASCENDING = 1
    DESCENDING = -1

LOCAL_STORE_PATH = Path(__file__).resolve().parents[1] / ".local_cache" / "saved_reports.json"


def _utc_now() -> datetime:
    return datetime.now(timezone.utc)


def _new_object_id() -> Any:
    if PYMONGO_AVAILABLE and ObjectId is not None:
        return ObjectId()
    import os

    return os.urandom(12).hex()


def _id_query_value(raw_id: str) -> Any:
    """Match either a native BSON ObjectId or a legacy string _id (e.g. seeded sample docs)."""
    if PYMONGO_AVAILABLE and ObjectId is not None and ObjectId.is_valid(raw_id):
        return {"$in": [ObjectId(raw_id), raw_id]}
    return raw_id


def _iso_str(val: Any) -> str:
    if isinstance(val, datetime):
        return val.isoformat()
    return str(val or "")


def _clean_doc(doc: dict[str, Any] | None) -> dict[str, Any] | None:
    """Convert MongoDB BSON types (ObjectId, datetime) into JSON-serializable API dicts."""
    if doc is None:
        return None
    out = dict(doc)
    raw_id = out.pop("_id", None)
    if raw_id is not None:
        out["id"] = str(raw_id)
    elif "id" in out:
        out["id"] = str(out["id"])

    for dt_field in ("created_at", "updated_at", "deleted_at"):
        if isinstance(out.get(dt_field), datetime):
            out[dt_field] = out[dt_field].isoformat()
    if isinstance(out.get("report_id"), ObjectId) if (PYMONGO_AVAILABLE and ObjectId is not None) else False:
        out["report_id"] = str(out["report_id"])
    return out


def _compute_abnormal_count(biomarkers: list[dict[str, Any]]) -> int:
    return sum(
        1
        for b in biomarkers
        if b.get("is_high")
        or b.get("is_low")
        or str(b.get("status") or "").lower() in {"high", "low", "abnormal"}
    )


class ReportRepository:
    """Repository managing dual-collection sync across `reports` and `biomarker_observations`
    plus read access to `biomarker_catalog`."""

    def __init__(self, *, force_local: bool = False, persist_local: bool = True) -> None:
        self._force_local = force_local
        self._persist_local = persist_local
        self._lock = threading.Lock()
        self._initialized = False
        self._mem: dict[str, dict[str, Any]] = {}
        self._mem_obs: list[dict[str, Any]] = []
        self._reports: Any = None
        self._observations: Any = None
        self._catalog: Any = None

    def _ensure_connected(self) -> None:
        if self._initialized:
            return
        with self._lock:
            if self._initialized:
                return
            if not self._force_local and settings.mongo_uri and PYMONGO_AVAILABLE:
                client = MongoClient(settings.mongo_uri, serverSelectionTimeoutMS=5000)
                db = client[settings.mongo_db_name]
                self._reports = db["reports"]
                self._observations = db["biomarker_observations"]
                self._catalog = db["biomarker_catalog"]
                self._ensure_indexes()
                logger.info("Connected to MongoDB database '%s'.", settings.mongo_db_name)
            elif self._persist_local:
                self._load_local()
            self._initialized = True

    def _ensure_indexes(self) -> None:
        """Ensure indexes matching `backend/scripts/init_db.py` EXACTLY to avoid Error 85 conflicts."""
        if self._reports is None or self._observations is None:
            return
        try:
            self._reports.create_index(
                [("profile_id", ASCENDING), ("deleted_at", ASCENDING), ("test_date", DESCENDING), ("created_at", DESCENDING)],
                name="idx_reports_timeline",
            )
            self._reports.create_index(
                [("profile_id", ASCENDING), ("deleted_at", ASCENDING), ("report_hash", ASCENDING)],
                name="idx_reports_duplicate_hash",
            )
            self._reports.create_index(
                [("profile_id", ASCENDING), ("deleted_at", ASCENDING), ("abnormal_count", DESCENDING)],
                name="idx_reports_needs_attention",
            )
            self._reports.create_index(
                [("profile_id", ASCENDING), ("deleted_at", ASCENDING), ("source", ASCENDING)],
                name="idx_reports_source",
            )
            self._reports.create_index(
                [("user_id", ASCENDING), ("created_at", DESCENDING)],
                name="idx_reports_user_created",
            )
            self._reports.create_index(
                [("user_id", ASCENDING), ("report_hash", ASCENDING)],
                name="idx_user_hash",
            )
            self._reports.create_index(
                [("user_id", ASCENDING), ("test_date", ASCENDING)],
                name="idx_user_test_date",
            )
            self._observations.create_index(
                [("profile_id", ASCENDING), ("canonical_key", ASCENDING), ("test_date", ASCENDING)],
                name="idx_obs_trend_series",
            )
            self._observations.create_index(
                [("report_id", ASCENDING)],
                name="idx_obs_report_cascade",
            )
            self._observations.create_index(
                [("profile_id", ASCENDING), ("status", ASCENDING), ("test_date", DESCENDING)],
                name="idx_obs_profile_abnormal",
            )
        except Exception as exc:
            logger.warning("Index creation skipped or partially applied: %s", exc)

    def _load_local(self) -> None:
        if LOCAL_STORE_PATH.exists():
            try:
                data = json.loads(LOCAL_STORE_PATH.read_text(encoding="utf-8"))
                if isinstance(data, dict):
                    self._mem = data
                    self._rebuild_local_observations()
            except Exception as exc:
                logger.warning("Could not load local dev store '%s': %s", LOCAL_STORE_PATH, exc)
                self._mem = {}

    def _flush_local(self) -> None:
        if self._reports is not None or not self._persist_local:
            return
        try:
            LOCAL_STORE_PATH.parent.mkdir(parents=True, exist_ok=True)
            tmp_path = LOCAL_STORE_PATH.with_suffix(".tmp")
            tmp_path.write_text(json.dumps(self._mem, default=str), encoding="utf-8")
            tmp_path.replace(LOCAL_STORE_PATH)
        except Exception as exc:
            logger.warning("Could not flush local dev store '%s': %s", LOCAL_STORE_PATH, exc)

    def _rebuild_local_observations(self) -> None:
        self._mem_obs = []
        for rec in self._mem.values():
            if rec.get("deleted_at") is None:
                self._mem_obs.extend(self._build_observation_docs(rec, use_object_id=False))

    def _build_observation_docs(
        self,
        record: dict[str, Any],
        *,
        use_object_id: bool,
    ) -> list[dict[str, Any]]:
        """Flatten numeric biomarkers of a report into time-series `biomarker_observations` docs."""
        report_id_str = str(record.get("id") or record.get("_id") or "")
        user_id = record["user_id"]
        profile_id = record.get("profile_id") or user_id
        test_date = record.get("test_date") or _iso_str(record.get("created_at"))[:10]
        lab_origin = record.get("lab_origin") or {}
        lab_name = lab_origin.get("lab_name") if isinstance(lab_origin, dict) else None
        now_val: Any = _utc_now() if use_object_id else _utc_now().isoformat()

        obs_docs: list[dict[str, Any]] = []
        for idx, b in enumerate(record.get("biomarkers") or []):
            val = b.get("canonical_value")
            if val is None:
                val = b.get("value_numeric")
            if val is None:
                continue
            canonical_key = b.get("canonical_key")
            if not canonical_key:
                continue
            doc_id = _new_object_id() if use_object_id else f"obs_{report_id_str}_{idx}"
            obs_docs.append(
                {
                    "_id": doc_id,
                    "report_id": report_id_str,
                    "user_id": user_id,
                    "profile_id": profile_id,
                    "canonical_key": canonical_key,
                    "loinc_code": b.get("loinc_code"),
                    "display_name": b.get("name") or canonical_key,
                    "category": b.get("category") or "General",
                    "test_date": test_date,
                    "canonical_value": float(val),
                    "canonical_unit": b.get("canonical_unit") or b.get("unit"),
                    "ref_min": b.get("ref_min"),
                    "ref_max": b.get("ref_max"),
                    "reference_range": b.get("reference_range"),
                    "status": b.get("status") or "unknown",
                    "lab_name": lab_name,
                    "created_at": now_val,
                }
            )
        return obs_docs

    def _sync_observations_for_report(self, record: dict[str, Any]) -> None:
        report_id_str = str(record["id"])
        if self._observations is not None:
            self._observations.delete_many({"report_id": report_id_str})
            docs = self._build_observation_docs(record, use_object_id=True)
            if docs:
                self._observations.insert_many(docs)
        else:
            self._mem_obs = [o for o in self._mem_obs if str(o.get("report_id")) != report_id_str]
            if record.get("deleted_at") is None:
                self._mem_obs.extend(self._build_observation_docs(record, use_object_id=False))

    @property
    def backend_name(self) -> str:
        self._ensure_connected()
        return "mongodb" if self._reports is not None else "local_json_dev"

    def get_catalog(self) -> list[dict[str, Any]]:
        """Return active biomarkers from MongoDB `biomarker_catalog` (with offline fallback)."""
        self._ensure_connected()
        if self._catalog is not None:
            try:
                docs = list(self._catalog.find({}).sort("canonical_key", ASCENDING))
                if docs:
                    return [_clean_doc(d) for d in docs if d]  # type: ignore[misc]
            except Exception as exc:
                logger.warning("Failed reading biomarker_catalog from MongoDB; using fallback: %s", exc)
        return [dict(item) for item in DEFAULT_BIOMARKER_CATALOG]

    def get_by_hash(
        self,
        user_id: str,
        report_hash: str,
        profile_id: str | None = None,
    ) -> dict[str, Any] | None:
        self._ensure_connected()
        if self._reports is not None:
            query: dict[str, Any] = {
                "user_id": user_id,
                "report_hash": report_hash,
                "deleted_at": None,
            }
            if profile_id:
                query["profile_id"] = profile_id
            return _clean_doc(self._reports.find_one(query))

        for rec in self._mem.values():
            if rec.get("deleted_at") is not None:
                continue
            if rec.get("user_id") == user_id and rec.get("report_hash") == report_hash:
                if profile_id and (rec.get("profile_id") or user_id) != profile_id:
                    continue
                return _clean_doc(rec)
        return None

    def has_hash(
        self,
        user_id: str,
        report_hash: str,
        profile_id: str | None = None,
    ) -> bool:
        return self.get_by_hash(user_id, report_hash, profile_id=profile_id) is not None

    def save(self, user_id: str, doc: dict[str, Any]) -> dict[str, Any]:
        """Insert a report with native BSON ObjectId + BSON datetime and sync biomarker_observations."""
        self._ensure_connected()
        now_dt = _utc_now()
        biomarkers = list(doc.get("biomarkers") or [])
        profile_id = doc.get("profile_id") or user_id
        oid = _new_object_id()
        id_str = str(oid)

        base_record: dict[str, Any] = {
            **doc,
            "user_id": user_id,
            "profile_id": profile_id,
            "title": doc.get("title") or "Laboratory Report",
            "source": doc.get("source") or "Manual Upload",
            "abnormal_count": _compute_abnormal_count(biomarkers),
            "biomarkers": biomarkers,
            "analysis": doc.get("analysis"),
            "deleted_at": None,
            "created_at": now_dt,
            "updated_at": now_dt,
        }

        if self._reports is not None:
            mongo_doc = {**base_record, "_id": oid}
            mongo_doc.pop("id", None)
            self._reports.insert_one(mongo_doc)
            cleaned = _clean_doc(mongo_doc)
            assert cleaned is not None
            self._sync_observations_for_report(cleaned)
            return cleaned

        local_doc = {
            **base_record,
            "id": id_str,
            "created_at": now_dt.isoformat(),
            "updated_at": now_dt.isoformat(),
        }
        self._mem[id_str] = local_doc
        self._sync_observations_for_report(local_doc)
        self._flush_local()
        return dict(local_doc)

    def get(
        self,
        user_id: str,
        report_id: str,
        profile_id: str | None = None,
    ) -> dict[str, Any] | None:
        self._ensure_connected()
        if self._reports is not None:
            query: dict[str, Any] = {
                "_id": _id_query_value(report_id),
                "user_id": user_id,
                "deleted_at": None,
            }
            if profile_id:
                query["profile_id"] = profile_id
            return _clean_doc(self._reports.find_one(query))

        rec = self._mem.get(report_id)
        if not rec or rec.get("user_id") != user_id or rec.get("deleted_at") is not None:
            return None
        if profile_id and (rec.get("profile_id") or user_id) != profile_id:
            return None
        return _clean_doc(rec)

    def update(
        self,
        user_id: str,
        report_id: str,
        updates: dict[str, Any],
    ) -> dict[str, Any] | None:
        """Update report metadata/biomarkers and re-sync `biomarker_observations`."""
        self._ensure_connected()
        existing = self.get(user_id, report_id)
        if not existing:
            return None

        now_dt = _utc_now()
        patch = dict(updates)
        if "biomarkers" in patch:
            patch["abnormal_count"] = _compute_abnormal_count(patch["biomarkers"])

        if self._reports is not None:
            patch["updated_at"] = now_dt
            self._reports.update_one(
                {"_id": _id_query_value(report_id), "user_id": user_id, "deleted_at": None},
                {"$set": patch},
            )
            updated = self.get(user_id, report_id)
            if updated:
                self._sync_observations_for_report(updated)
            return updated

        patch["updated_at"] = now_dt.isoformat()
        self._mem[report_id] = {**self._mem[report_id], **patch}
        updated = _clean_doc(self._mem[report_id])
        if updated:
            self._sync_observations_for_report(updated)
        self._flush_local()
        return updated

    def list_for_user(
        self,
        user_id: str,
        *,
        profile_id: str | None = None,
        search: str | None = None,
        filter_by: str | None = None,
    ) -> list[dict[str, Any]]:
        """List non-deleted reports ordered by test_date desc, created_at desc."""
        self._ensure_connected()
        if self._reports is not None:
            query: dict[str, Any] = {"user_id": user_id, "deleted_at": None}
            if profile_id:
                query["profile_id"] = profile_id
            if filter_by == "needs_attention":
                query["abnormal_count"] = {"$gt": 0}
            elif filter_by == "lab_delivered":
                query["source"] = "Lab Delivered"
            elif filter_by == "ai_analyzed":
                query["analysis"] = {"$ne": None}
            docs = list(
                self._reports.find(query).sort(
                    [("test_date", DESCENDING), ("created_at", DESCENDING)]
                )
            )
            items = [_clean_doc(d) for d in docs if d]
        else:
            items = []
            for rec in self._mem.values():
                if rec.get("user_id") != user_id or rec.get("deleted_at") is not None:
                    continue
                if profile_id and (rec.get("profile_id") or user_id) != profile_id:
                    continue
                if filter_by == "needs_attention" and int(rec.get("abnormal_count") or 0) <= 0:
                    continue
                if filter_by == "lab_delivered" and rec.get("source") != "Lab Delivered":
                    continue
                if filter_by == "ai_analyzed" and not rec.get("analysis"):
                    continue
                cleaned = _clean_doc(rec)
                if cleaned:
                    items.append(cleaned)
            items.sort(
                key=lambda x: (str(x.get("test_date") or ""), str(x.get("created_at") or "")),
                reverse=True,
            )

        if search and search.strip():
            q = search.strip().lower()
            filtered: list[dict[str, Any]] = []
            for item in items:
                if not item:
                    continue
                title = str(item.get("title") or "").lower()
                lab_name = str((item.get("lab_origin") or {}).get("lab_name") or "").lower()
                bios = " ".join(
                    f"{b.get('name', '')} {b.get('canonical_key', '')} {b.get('raw_name', '')}"
                    for b in (item.get("biomarkers") or [])
                ).lower()
                if q in title or q in lab_name or q in bios:
                    filtered.append(item)
            return filtered

        return [i for i in items if i is not None]

    def list_tracked_biomarkers(
        self,
        user_id: str,
        *,
        profile_id: str | None = None,
    ) -> list[dict[str, Any]]:
        """Summarize every distinct canonical biomarker tracked for a profile."""
        self._ensure_connected()
        pid = profile_id or user_id
        if self._observations is not None:
            docs = list(
                self._observations.find({"user_id": user_id, "profile_id": pid}).sort(
                    [("test_date", ASCENDING), ("created_at", ASCENDING)]
                )
            )
            rows = [_clean_doc(d) for d in docs if d]
        else:
            rows = sorted(
                [
                    dict(o)
                    for o in self._mem_obs
                    if o.get("user_id") == user_id and (o.get("profile_id") or user_id) == pid
                ],
                key=lambda o: (str(o.get("test_date") or ""), str(o.get("created_at") or "")),
            )

        grouped: dict[str, list[dict[str, Any]]] = {}
        for row in rows:
            if not row:
                continue
            key = str(row.get("canonical_key") or "")
            if key:
                grouped.setdefault(key, []).append(row)

        summary: list[dict[str, Any]] = []
        for key, pts in sorted(grouped.items()):
            latest = pts[-1]
            summary.append(
                {
                    "canonical_key": key,
                    "display_name": latest.get("display_name") or key,
                    "loinc_code": latest.get("loinc_code"),
                    "category": latest.get("category") or "General",
                    "latest_value": latest.get("canonical_value"),
                    "unit": latest.get("canonical_unit"),
                    "status": latest.get("status") or "unknown",
                    "latest_test_date": latest.get("test_date"),
                    "data_points": len(pts),
                }
            )
        return summary

    def get_biomarker_trend(
        self,
        user_id: str,
        canonical_key: str,
        *,
        profile_id: str | None = None,
    ) -> list[dict[str, Any]]:
        """Return chronologically sorted observations for a single canonical biomarker."""
        self._ensure_connected()
        pid = profile_id or user_id
        if self._observations is not None:
            docs = list(
                self._observations.find(
                    {"user_id": user_id, "profile_id": pid, "canonical_key": canonical_key}
                ).sort([("test_date", ASCENDING), ("created_at", ASCENDING)])
            )
            return [c for d in docs if (c := _clean_doc(d)) is not None]

        pts = [
            _clean_doc(o)
            for o in self._mem_obs
            if o.get("user_id") == user_id
            and (o.get("profile_id") or user_id) == pid
            and o.get("canonical_key") == canonical_key
        ]
        valid = [p for p in pts if p is not None]
        valid.sort(key=lambda o: (str(o.get("test_date") or ""), str(o.get("created_at") or "")))
        return valid

    def save_analysis(self, user_id: str, report_id: str, analysis: dict[str, Any]) -> None:
        self._ensure_connected()
        now_dt = _utc_now()
        if self._reports is not None:
            self._reports.update_one(
                {"_id": _id_query_value(report_id), "user_id": user_id, "deleted_at": None},
                {"$set": {"analysis": analysis, "updated_at": now_dt}},
            )
        elif report_id in self._mem and self._mem[report_id]["user_id"] == user_id:
            self._mem[report_id]["analysis"] = analysis
            self._mem[report_id]["updated_at"] = now_dt.isoformat()
            self._flush_local()

    def delete(self, user_id: str, report_id: str) -> bool:
        """Soft-delete report (`deleted_at` BSON datetime) and cascade hard-delete observations."""
        self._ensure_connected()
        now_dt = _utc_now()
        if self._reports is not None:
            res = self._reports.update_one(
                {"_id": _id_query_value(report_id), "user_id": user_id, "deleted_at": None},
                {"$set": {"deleted_at": now_dt, "updated_at": now_dt}},
            )
            if res.modified_count > 0:
                if self._observations is not None:
                    self._observations.delete_many({"report_id": report_id})
                return True
            return False

        rec = self._mem.get(report_id)
        if rec and rec["user_id"] == user_id and rec.get("deleted_at") is None:
            rec["deleted_at"] = now_dt.isoformat()
            rec["updated_at"] = now_dt.isoformat()
            self._mem_obs = [o for o in self._mem_obs if str(o.get("report_id")) != report_id]
            self._flush_local()
            return True
        return False

    def delete_all(self, user_id: str, *, profile_id: str | None = None) -> int:
        """Soft-delete all reports for a user/profile and cascade hard-delete observations."""
        self._ensure_connected()
        now_dt = _utc_now()
        if self._reports is not None:
            query: dict[str, Any] = {"user_id": user_id, "deleted_at": None}
            if profile_id:
                query["profile_id"] = profile_id
            ids = [str(d["_id"]) for d in self._reports.find(query, {"_id": 1})]
            if not ids:
                return 0
            res = self._reports.update_many(query, {"$set": {"deleted_at": now_dt, "updated_at": now_dt}})
            if self._observations is not None:
                self._observations.delete_many({"report_id": {"$in": ids}})
            return int(res.modified_count)

        to_delete = [
            k
            for k, v in self._mem.items()
            if v.get("user_id") == user_id
            and v.get("deleted_at") is None
            and (not profile_id or (v.get("profile_id") or user_id) == profile_id)
        ]
        for k in to_delete:
            self._mem[k]["deleted_at"] = now_dt.isoformat()
            self._mem[k]["updated_at"] = now_dt.isoformat()
        if to_delete:
            deleted_set = set(to_delete)
            self._mem_obs = [o for o in self._mem_obs if str(o.get("report_id")) not in deleted_set]
            self._flush_local()
        return len(to_delete)


repo = ReportRepository()


def get_repo() -> ReportRepository:
    """FastAPI dependency provider for ReportRepository (injectable & swappable in tests)."""
    return repo
