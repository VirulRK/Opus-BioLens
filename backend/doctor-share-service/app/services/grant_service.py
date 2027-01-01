"""Shared grant resolution, Rule 3 report projection, and patient serialization logic."""
from __future__ import annotations

from datetime import datetime, timedelta
from typing import Any

from app.constants import (
    COL_GRANTS,
    COL_PROFILES,
    COL_REPORTS,
    COL_USERS,
    DEFAULT_PATIENT_NAME,
    MAX_DURATION_DAYS,
    REPORT_PORTAL_PROJECTION,
    USER_NAME_ONLY_PROJECTION,
    ErrorCode,
    GrantStatus,
    PortalSessionStatus,
    RevokedBy,
)
from app.db import DatabaseManager, format_utc, parse_utc, utc_now
from app.errors import ServiceError
from app.services.blob_service import BlobService
from app.services.token_service import evaluate_unlock_window


def resolve_report_title(report: dict[str, Any]) -> str:
    return str(report.get("title") or report.get("report_type") or "Medical Report")


def resolve_lab_name(report: dict[str, Any]) -> str | None:
    lab = report.get("laboratory_name")
    if lab:
        return str(lab)
    origin = report.get("lab_origin")
    if isinstance(origin, dict) and origin.get("lab_name"):
        return str(origin["lab_name"])
    return None


def _compute_age_bracket(profile: dict[str, Any], now: datetime) -> str | None:
    explicit = profile.get("age_bracket")
    if isinstance(explicit, str) and explicit.strip():
        return explicit.strip()

    year: int | None = None
    birth_year = profile.get("birth_year")
    if isinstance(birth_year, int):
        year = birth_year
    else:
        dob = profile.get("date_of_birth")
        if isinstance(dob, str) and len(dob) >= 4 and dob[:4].isdigit():
            year = int(dob[:4])

    if year is None or year <= 1900 or year > now.year:
        return None
    age = now.year - year
    if age < 18:
        return "Under 18"
    lower = (age // 10) * 10
    return f"{lower}-{lower + 9}"


def _format_weight(profile: dict[str, Any]) -> str | None:
    raw = profile.get("weight_kg")
    if raw is None:
        raw = profile.get("weight")
    if raw is None:
        return None
    if isinstance(raw, bool):
        return None
    if isinstance(raw, (int, float)):
        return f"{raw:g} kg"
    text = str(raw).strip()
    return text or None


def resolve_patient_summary(
    db: DatabaseManager,
    profile_id: str,
    now: datetime | None = None,
) -> dict[str, Any]:
    """Build portal-safe patient summary without email, password, NIC, phone, or exact DOB."""
    current = now or utc_now()
    profile = (
        db.col(COL_PROFILES).find_one(
            {"_id": profile_id},
            {
                "full_name": 1,
                "display_name": 1,
                "name": 1,
                "user_id": 1,
                "owner_user_id": 1,
                "gender": 1,
                "age_bracket": 1,
                "birth_year": 1,
                "blood_type": 1,
                "weight_kg": 1,
                "weight": 1,
            },
        )
        or {}
    )

    full_name = profile.get("full_name") or profile.get("display_name") or profile.get("name")
    if not full_name:
        user_id = profile.get("user_id") or profile.get("owner_user_id")
        if user_id:
            user_doc = db.col(COL_USERS).find_one({"_id": user_id}, USER_NAME_ONLY_PROJECTION)
            if user_doc and user_doc.get("full_name"):
                full_name = user_doc["full_name"]

    return {
        "full_name": str(full_name or DEFAULT_PATIENT_NAME),
        "gender": profile.get("gender"),
        "age_bracket": _compute_age_bracket(profile, current),
        "blood_type": profile.get("blood_type"),
        "weight": _format_weight(profile),
    }


def compute_grant_status(grant: dict[str, Any], now: datetime | None = None) -> GrantStatus:
    """Compute canonical patient-facing status for a temporary access grant."""
    current = now or utc_now()
    if grant.get("is_revoked"):
        if grant.get("revoked_by") == RevokedBy.DOCTOR.value:
            return GrantStatus.REMOVED_BY_DOCTOR
        return GrantStatus.REVOKED
    if current > parse_utc(grant["expires_at"]):
        return GrantStatus.EXPIRED
    return GrantStatus.ACTIVE


def compute_portal_status(
    grant: dict[str, Any],
    unlocked_at: str | None,
    now: datetime | None = None,
) -> tuple[PortalSessionStatus, datetime | None]:
    """Compute doctor-facing portal status and current unlock expiration timestamp."""
    current = now or utc_now()
    if grant.get("is_revoked"):
        status = (
            PortalSessionStatus.REMOVED_BY_DOCTOR
            if grant.get("revoked_by") == RevokedBy.DOCTOR.value
            else PortalSessionStatus.REVOKED
        )
        return status, None
    if current > parse_utc(grant["expires_at"]):
        return PortalSessionStatus.EXPIRED, None
    is_unlocked, unlocked_until = evaluate_unlock_window(grant["created_at"], unlocked_at, now=current)
    if not is_unlocked:
        return PortalSessionStatus.LOCKED_OTP_REQUIRED, None
    return PortalSessionStatus.ACTIVE, unlocked_until


def get_grant_or_404(db: DatabaseManager, grant_id: str) -> dict[str, Any]:
    grant = db.col(COL_GRANTS).find_one({"_id": grant_id})
    if not grant:
        raise ServiceError(ErrorCode.GRANT_NOT_FOUND, "Doctor share pass not found.", 404)
    return grant


def validate_owned_reports(
    db: DatabaseManager,
    profile_id: str,
    report_ids: list[str],
) -> list[dict[str, Any]]:
    """Verify every requested report exists, belongs to profile_id, and is not soft-deleted."""
    docs = list(
        db.col(COL_REPORTS).find(
            {
                "_id": {"$in": report_ids},
                "profile_id": profile_id,
                "deleted_at": None,
            },
            REPORT_PORTAL_PROJECTION,
        )
    )
    by_id = {str(doc["_id"]): doc for doc in docs}
    missing = [rid for rid in report_ids if rid not in by_id]
    if missing:
        raise ServiceError(
            ErrorCode.INVALID_REPORTS,
            "One or more selected reports do not exist, are deleted, or belong to another profile.",
            400,
            details={"invalid_report_ids": missing},
        )
    return [by_id[rid] for rid in report_ids]


def cap_expiry_to_max(candidate: datetime, now: datetime) -> datetime:
    """Cap an expiration timestamp to MAX_DURATION_DAYS from now."""
    max_allowed = now + timedelta(days=MAX_DURATION_DAYS)
    return min(candidate, max_allowed)


def serialize_pass(grant: dict[str, Any], now: datetime | None = None) -> dict[str, Any]:
    status = compute_grant_status(grant, now=now)
    report_ids = list(grant.get("shared_report_ids", []))
    return {
        "id": str(grant["_id"]),
        "profile_id": str(grant["profile_id"]),
        "created_by_user_id": str(grant["created_by_user_id"]),
        "session_name": grant.get("session_name"),
        "shared_report_ids": report_ids,
        "report_titles": list(grant.get("report_titles", [])),
        "reports_count": len(report_ids),
        "duration_config": grant["duration_config"],
        "created_at": grant["created_at"],
        "updated_at": grant["updated_at"],
        "expires_at": grant["expires_at"],
        "is_revoked": bool(grant.get("is_revoked", False)),
        "revoked_at": grant.get("revoked_at"),
        "revoked_by": grant.get("revoked_by"),
        "status": status.value,
        "extension_request": grant.get("extension_request"),
    }


def serialize_report_summary(report: dict[str, Any], blob_svc: BlobService, now: datetime | None = None) -> dict[str, Any]:
    file_info = blob_svc.describe_original_file(report, now=now)
    biomarkers = report.get("biomarkers") or []
    return {
        "id": str(report["_id"]),
        "title": resolve_report_title(report),
        "laboratory_name": resolve_lab_name(report),
        "test_date": report.get("test_date"),
        "source": report.get("source"),
        "abnormal_count": int(report.get("abnormal_count") or 0),
        "total_biomarkers": len(biomarkers) if isinstance(biomarkers, list) else 0,
        "is_ai_analyzed": bool(report.get("is_ai_analyzed") or report.get("analysis")),
        "has_original_file": bool(file_info["available"]),
        "original_file_name": report.get("original_file_name") or file_info.get("file_name"),
        "original_file_size_bytes": file_info.get("size_bytes"),
    }


def _serialize_biomarker(item: dict[str, Any]) -> dict[str, Any]:
    value_num = item.get("value_numeric")
    ref_min = item.get("ref_min")
    ref_max = item.get("ref_max")
    return {
        "name": str(item.get("name") or item.get("raw_name") or "Biomarker"),
        "raw_name": item.get("raw_name"),
        "value_numeric": float(value_num) if isinstance(value_num, (int, float)) else None,
        "value_raw": str(item["value_raw"]) if item.get("value_raw") is not None else None,
        "unit": item.get("unit"),
        "ref_min": float(ref_min) if isinstance(ref_min, (int, float)) else None,
        "ref_max": float(ref_max) if isinstance(ref_max, (int, float)) else None,
        "reference_range": item.get("reference_range"),
        "status": item.get("status"),
    }


def _serialize_portal_report(
    report: dict[str, Any],
    blob_svc: BlobService,
    now: datetime,
) -> dict[str, Any]:
    """Allowlist-serialize a report strictly excluding analysis and snapshot (Rule 3)."""
    raw_biomarkers = report.get("biomarkers") or []
    return {
        "id": str(report["_id"]),
        "title": resolve_report_title(report),
        "laboratory_name": resolve_lab_name(report),
        "test_date": report.get("test_date"),
        "source": report.get("source"),
        "abnormal_count": int(report.get("abnormal_count") or 0),
        "original_file": blob_svc.describe_original_file(report, now=now),
        "biomarkers": [_serialize_biomarker(b) for b in raw_biomarkers if isinstance(b, dict)],
    }


def build_portal_bundle(
    db: DatabaseManager,
    blob_svc: BlobService,
    grant: dict[str, Any],
    *,
    status: PortalSessionStatus,
    unlocked_until: datetime | None,
    now: datetime | None = None,
) -> dict[str, Any]:
    """Build a PortalBundle; strictly returns reports=[] whenever status != active."""
    current = now or utc_now()
    profile_id = str(grant["profile_id"])
    shared_ids = list(grant.get("shared_report_ids", []))
    patient = resolve_patient_summary(db, profile_id, now=current)

    reports_out: list[dict[str, Any]] = []
    if status == PortalSessionStatus.ACTIVE and shared_ids:
        # Rule 3: project out analysis and snapshot at the database layer.
        docs = list(
            db.col(COL_REPORTS).find(
                {"_id": {"$in": shared_ids}, "profile_id": profile_id, "deleted_at": None},
                REPORT_PORTAL_PROJECTION,
            )
        )
        by_id = {str(d["_id"]): d for d in docs}
        for rid in shared_ids:
            if rid in by_id:
                reports_out.append(_serialize_portal_report(by_id[rid], blob_svc, current))

    can_request_extension = status in {
        PortalSessionStatus.ACTIVE,
        PortalSessionStatus.LOCKED_OTP_REQUIRED,
        PortalSessionStatus.EXPIRED,
    }

    return {
        "grant_id": str(grant["_id"]),
        "session_name": grant.get("session_name"),
        "patient": patient,
        "status": status.value,
        "created_at": grant["created_at"],
        "expires_at": grant["expires_at"],
        "unlocked_until": format_utc(unlocked_until) if unlocked_until else None,
        "requires_unlock": status == PortalSessionStatus.LOCKED_OTP_REQUIRED,
        "can_request_extension": can_request_extension,
        "revoked_at": grant.get("revoked_at"),
        "revoked_by": grant.get("revoked_by"),
        "extension_request": grant.get("extension_request"),
        "reports_count": len(shared_ids),
        "reports": reports_out,
    }
