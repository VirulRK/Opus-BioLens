"""MongoDB & dev-memory repository for BioLens Lab Admin Portal.

Covers `labs`, `lab_deliveries`, `reports`, `biomarker_observations`, and `notifications`.
Uses native BSON ObjectId and UTC BSON datetime on MongoDB writes, with a clean
in-memory fallback when `DEV_MODE=true` and `MONGO_URI` is not configured.
"""
from __future__ import annotations

import logging
import re
from typing import Any

from bson import ObjectId
from pymongo import DESCENDING, MongoClient

from app.config import Settings, get_settings
from app.db import serialize_doc, utc_now
from app.errors import AdminServiceError

logger = logging.getLogger(__name__)

DEFAULT_LAB_BRANCH: dict[str, Any] = {
    "lab_id": "lab_asiri_colombo_05",
    "lab_name": "Asiri Health Laboratories",
    "branch_name": "Narahenpita Central Lab (Colombo 05)",
    "accreditation_no": "SLMC-LAB-2048",
    "address": "181 Kirula Road, Narahenpita, Colombo 05",
    "phone": "+94 11 452 3355",
    "email": "reports@asirihealth.lk",
    "verification_status": "verified",
}

DEFAULT_PATIENTS: list[dict[str, Any]] = [
    {
        "user_id": "user_sample_001",
        "profile_id": "prof_sample_001",
        "mobile_number": "077 412 8890",
        "full_name": "Vidath Abeywardena",
        "display_label": "Vidath Abeywardena (077 412 8890)",
    },
    {
        "user_id": "user_sample_002",
        "profile_id": "prof_sample_002",
        "mobile_number": "071 584 2219",
        "full_name": "Kamala Perera",
        "display_label": "Kamala Perera (071 584 2219)",
    },
    {
        "user_id": "user_sample_003",
        "profile_id": "prof_sample_003",
        "mobile_number": "076 903 4412",
        "full_name": "Sandun Ranbandara",
        "display_label": "Sandun Ranbandara (076 903 4412)",
    },
]


def normalize_mobile_digits(raw: str) -> str:
    """Strip formatting and normalize Sri Lankan +94 / 0 prefixes to comparable digits."""
    digits = re.sub(r"\D+", "", raw or "")
    if digits.startswith("94") and len(digits) >= 11:
        return digits[2:]
    if digits.startswith("0") and len(digits) >= 10:
        return digits[1:]
    return digits


def mobile_matches(stored_mobile: str, query: str) -> bool:
    """Return True if a stored mobile number matches the user's partial or full mobile query."""
    q_digits = re.sub(r"\D+", "", query or "")
    if not q_digits:
        return False
    stored_digits = re.sub(r"\D+", "", stored_mobile or "")
    if not stored_digits:
        return False

    q_norm = normalize_mobile_digits(q_digits)
    s_norm = normalize_mobile_digits(stored_digits)
    # Also strip a single leading 0 on partial local queries like "0774" -> "774"
    q_partial = q_digits[1:] if q_digits.startswith("0") else q_digits
    if q_partial.startswith("94") and len(q_partial) > 2:
        q_partial = q_partial[2:]

    return (
        q_digits in stored_digits
        or (bool(q_norm) and q_norm in s_norm)
        or (bool(q_partial) and q_partial in s_norm)
    )


def _serialize_with_object_id(doc: dict[str, Any] | None) -> dict[str, Any] | None:
    if doc is None:
        return None
    converted: dict[str, Any] = {}
    for k, v in doc.items():
        if isinstance(v, ObjectId):
            converted[k] = str(v)
        else:
            converted[k] = v
    result = serialize_doc(converted)
    if result is not None and "_id" in result:
        result["id"] = str(result.pop("_id"))
    return result


class LabRepository:
    """Data-access layer for partner laboratory branch metadata and report deliveries."""

    def __init__(self, settings: Settings | None = None, db: Any | None = None) -> None:
        self._settings = settings or get_settings()
        self._client: MongoClient[Any] | None = None
        self._db: Any = db
        self._mem_branch: dict[str, Any] = dict(DEFAULT_LAB_BRANCH)
        self._mem_deliveries: list[dict[str, Any]] = []

    def _get_db(self) -> Any | None:
        if self._db is not None:
            return self._db
        if not self._settings.mongo_uri:
            if self._settings.dev_mode:
                return None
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

    def get_lab_branch(self, lab_id: str) -> dict[str, Any]:
        """Return partner lab metadata from MongoDB `labs` or local dev branch."""
        db = self._get_db()
        if db is not None:
            doc = db["labs"].find_one({"$or": [{"_id": lab_id}, {"lab_id": lab_id}]})
            if doc:
                cleaned = _serialize_with_object_id(doc) or {}
                cleaned.setdefault("lab_id", cleaned.get("id", lab_id))
                return cleaned
        return dict(self._mem_branch)

    def update_lab_branch(self, lab_id: str, updates: dict[str, Any]) -> dict[str, Any]:
        """Update editable partner lab branch metadata."""
        clean_updates = {k: v for k, v in updates.items() if v is not None}
        now = utc_now()
        db = self._get_db()
        if db is not None:
            db["labs"].update_one(
                {"$or": [{"_id": lab_id}, {"lab_id": lab_id}]},
                {"$set": {**clean_updates, "updated_at": now}},
                upsert=True,
            )
            return self.get_lab_branch(lab_id)
        self._mem_branch = {**self._mem_branch, **clean_updates}
        return dict(self._mem_branch)

    def lookup_patient(self, query: str) -> list[dict[str, Any]]:
        """Search BioLens patient profiles by mobile number (supports 07x, +947x, spaces)."""
        digits = re.sub(r"\D+", "", query or "")
        if not digits:
            return []

        core = digits[2:] if digits.startswith("94") and len(digits) > 2 else digits
        core = core[1:] if core.startswith("0") and len(core) > 1 else core
        # Build a regex that allows spaces/dashes between digits so formatted numbers match
        flex_pattern = r"[\s\-]*".join(re.escape(ch) for ch in core)

        db = self._get_db()
        if db is not None and flex_pattern:
            users = list(
                db["users"]
                .find(
                    {
                        "$or": [
                            {"mobile_number": {"$regex": flex_pattern}},
                            {"phone": {"$regex": flex_pattern}},
                            {"phone_number": {"$regex": flex_pattern}},
                        ]
                    },
                    {"password_hash": 0},
                )
                .limit(8)
            )
            results: list[dict[str, Any]] = []
            for u in users:
                uid = str(u["_id"])
                prof = db["profiles"].find_one({"user_id": uid}) or {}
                pid = str(prof.get("_id") or uid)
                mobile = str(
                    u.get("mobile_number")
                    or u.get("phone")
                    or u.get("phone_number")
                    or prof.get("mobile_number")
                    or ""
                )
                full_name = str(
                    u.get("full_name") or prof.get("name") or u.get("username") or mobile
                )
                results.append(
                    {
                        "user_id": uid,
                        "profile_id": pid,
                        "mobile_number": mobile,
                        "full_name": full_name,
                        "display_label": f"{full_name} ({mobile})",
                    }
                )
            if results:
                return results

        return [p for p in DEFAULT_PATIENTS if mobile_matches(p["mobile_number"], query)]

    def create_delivery(
        self,
        *,
        lab_branch: dict[str, Any],
        target_user_id: str,
        target_profile_id: str,
        patient_mobile: str,
        patient_name: str | None = None,
        report_title: str,
        test_date: str,
        filename: str,
        report_hash: str,
        status: str,
        biomarkers: list[dict[str, Any]],
        notes: str | None = None,
    ) -> dict[str, Any]:
        """Persist verified report to reports, observations, lab_deliveries, and notifications."""
        now = utc_now()
        abnormal_count = sum(
            1
            for b in biomarkers
            if b.get("is_high")
            or b.get("is_low")
            or str(b.get("status") or "").lower() in {"high", "low", "abnormal"}
        )

        report_oid = ObjectId()
        delivery_oid = ObjectId()
        report_id_str = str(report_oid)

        delivery_doc: dict[str, Any] = {
            "_id": delivery_oid,
            "lab_id": lab_branch.get("lab_id", DEFAULT_LAB_BRANCH["lab_id"]),
            "lab_name": lab_branch.get("lab_name", DEFAULT_LAB_BRANCH["lab_name"]),
            "report_id": report_id_str if status == "delivered" else None,
            "target_user_id": target_user_id,
            "target_profile_id": target_profile_id,
            "patient_mobile": patient_mobile,
            "patient_name": patient_name,
            "report_title": report_title,
            "test_date": test_date,
            "filename": filename,
            "report_hash": report_hash,
            "status": status,
            "biomarker_count": len(biomarkers),
            "abnormal_count": abnormal_count,
            "biomarkers": biomarkers,
            "notes": notes,
            "delivered_at": now,
        }

        db = self._get_db()
        if db is not None:
            if status == "delivered":
                report_doc = {
                    "_id": report_oid,
                    "user_id": target_user_id,
                    "profile_id": target_profile_id,
                    "title": report_title,
                    "source": "Lab Delivered",
                    "lab_origin": {
                        "lab_id": lab_branch.get("lab_id"),
                        "lab_name": lab_branch.get("lab_name"),
                        "branch_name": lab_branch.get("branch_name"),
                        "verified": True,
                    },
                    "filename": filename,
                    "report_hash": report_hash,
                    "test_date": test_date,
                    "abnormal_count": abnormal_count,
                    "biomarkers": biomarkers,
                    "analysis": None,
                    "deleted_at": None,
                    "created_at": now,
                    "updated_at": now,
                }
                db["reports"].insert_one(report_doc)

                obs_docs = []
                for b in biomarkers:
                    val = b.get("canonical_value")
                    if val is None:
                        val = b.get("value_numeric")
                    if val is None:
                        continue
                    key = b.get("canonical_key") or str(b.get("name", "")).lower().replace(" ", "_")
                    obs_docs.append(
                        {
                            "_id": ObjectId(),
                            "report_id": report_id_str,
                            "user_id": target_user_id,
                            "profile_id": target_profile_id,
                            "canonical_key": key,
                            "display_name": b.get("name") or key,
                            "test_date": test_date,
                            "canonical_value": float(val),
                            "canonical_unit": b.get("canonical_unit") or b.get("unit"),
                            "ref_min": b.get("ref_min"),
                            "ref_max": b.get("ref_max"),
                            "reference_range": b.get("reference_range"),
                            "status": b.get("status") or "unknown",
                            "lab_name": lab_branch.get("lab_name"),
                            "created_at": now,
                        }
                    )
                if obs_docs:
                    db["biomarker_observations"].insert_many(obs_docs)

                db["notifications"].insert_one(
                    {
                        "_id": ObjectId(),
                        "user_id": target_user_id,
                        "profile_id": target_profile_id,
                        "type": "lab_delivery",
                        "title": f"New Verified Lab Report from {lab_branch.get('lab_name')}",
                        "body": f"{report_title} ({len(biomarkers)} biomarkers) is ready to view.",
                        "report_id": report_id_str,
                        "is_read": False,
                        "created_at": now,
                    }
                )

            db["lab_deliveries"].insert_one(delivery_doc)
            cleaned = _serialize_with_object_id(delivery_doc)
            assert cleaned is not None
            return cleaned

        serialized = _serialize_with_object_id(delivery_doc)
        assert serialized is not None
        self._mem_deliveries.insert(0, serialized)
        return dict(serialized)

    def list_deliveries(
        self,
        lab_id: str,
        *,
        status: str | None = None,
        search: str | None = None,
        limit: int = 100,
    ) -> list[dict[str, Any]]:
        """List recent lab report deliveries for the partner lab dashboard."""
        db = self._get_db()
        if db is not None:
            query: dict[str, Any] = {"lab_id": lab_id}
            if status and status != "all":
                query["status"] = status
            docs = list(
                db["lab_deliveries"]
                .find(query)
                .sort("delivered_at", DESCENDING)
                .limit(limit)
            )
            items = [_serialize_with_object_id(d) for d in docs if d]
        else:
            items = [
                dict(d)
                for d in self._mem_deliveries
                if d.get("lab_id") == lab_id
                and (not status or status == "all" or d.get("status") == status)
            ][:limit]

        valid = [i for i in items if i is not None]
        if search and search.strip():
            q = search.strip().lower()
            valid = [
                i
                for i in valid
                if mobile_matches(str(i.get("patient_mobile", "")), q)
                or q in str(i.get("patient_mobile", "")).lower()
                or q in str(i.get("patient_name", "")).lower()
                or q in str(i.get("report_title", "")).lower()
                or q in str(i.get("filename", "")).lower()
            ]
        return valid


_lab_repository = LabRepository()


def get_lab_repository() -> LabRepository:
    """FastAPI dependency provider for LabRepository (injectable in tests)."""
    return _lab_repository
