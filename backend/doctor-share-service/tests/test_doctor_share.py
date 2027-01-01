"""Comprehensive integration tests for the BioLens Doctor Share Service."""
from __future__ import annotations

import hashlib
import re
from datetime import datetime, timedelta, timezone
from pathlib import Path
from unittest.mock import patch

import jwt
import pytest
from fastapi.testclient import TestClient

from app.config import Settings
from app.constants import (
    ACCESS_CODE_CHARSET,
    COL_AUDIT_LOGS,
    COL_GRANTS,
    COL_NOTIFICATIONS,
    COL_PROFILE_ACCESS,
    COL_PROFILES,
    COL_REPORTS,
    COL_USERS,
    EVENT_CATEGORY_DOCTOR_ACCESS,
    IDX_GRANTS_TOKEN_HASH,
    NOTIFICATION_TYPE_DOCTOR_QR,
)
from app.db import DatabaseManager, format_utc
from app.main import app
from app.services.blob_service import BlobService
from app.services.token_service import rate_limiter

OWNER_ID = "user_owner_01"
PRIV_DELEGATE_ID = "user_priv_02"
VIEW_DELEGATE_ID = "user_view_03"
STRANGER_ID = "user_stranger_04"
PROFILE_ID = "prof_01"
OTHER_PROFILE_ID = "prof_02"
REPORT_1 = "rep_01"
REPORT_2 = "rep_02"
REPORT_DELETED = "rep_del"
REPORT_OLD = "rep_old"
REPORT_OTHER = "rep_other"
TEST_JWT_SECRET = "test-jwt-secret-value-at-least-32-bytes"
TEST_PORTAL_SECRET = "test-portal-secret-value-at-least-32-bytes"


def _make_user_token(user_id: str) -> dict[str, str]:
    token = jwt.encode({"sub": user_id}, TEST_JWT_SECRET, algorithm="HS256")
    return {"Authorization": f"Bearer {token}"}


def _seed_db(test_db: DatabaseManager, now: datetime) -> None:
    now_iso = format_utc(now)
    old_iso = format_utc(now - timedelta(days=95))

    test_db.col(COL_USERS).insert_one(
        {
            "_id": OWNER_ID,
            "full_name": "Kamal Silva",
            "email": "kamal@secret.example",
            "password_hash": "$2b$12$secret",
            "nic": "199012345678",
            "phone": "+94771234567",
            "date_of_birth": "1990-05-14",
        }
    )
    # Profile intentionally omits full_name to test fallback to users ({"full_name": 1} ONLY).
    test_db.col(COL_PROFILES).insert_one(
        {
            "_id": PROFILE_ID,
            "user_id": OWNER_ID,
            "gender": "Male",
            "age_bracket": "30-39",
            "blood_type": "A+",
            "weight_kg": 68,
            "created_at": now_iso,
        }
    )
    test_db.col(COL_PROFILES).insert_one(
        {
            "_id": OTHER_PROFILE_ID,
            "user_id": STRANGER_ID,
            "full_name": "Other Patient",
            "created_at": now_iso,
        }
    )
    test_db.col(COL_PROFILE_ACCESS).insert_one(
        {
            "_id": "pa_priv",
            "profile_id": PROFILE_ID,
            "grantee_user_id": PRIV_DELEGATE_ID,
            "role": "privileged",
            "status": "active",
        }
    )
    test_db.col(COL_PROFILE_ACCESS).insert_one(
        {
            "_id": "pa_view",
            "profile_id": PROFILE_ID,
            "grantee_user_id": VIEW_DELEGATE_ID,
            "role": "view_only",
            "status": "active",
        }
    )

    common_bio = [
        {
            "name": "Hemoglobin",
            "raw_name": "Hb",
            "value_numeric": 13.8,
            "value_raw": "13.8",
            "unit": "g/dL",
            "ref_min": 13.0,
            "ref_max": 17.5,
            "reference_range": "13.0-17.5",
            "status": "normal",
        }
    ]
    test_db.col(COL_REPORTS).insert_one(
        {
            "_id": REPORT_1,
            "profile_id": PROFILE_ID,
            "report_type": "Complete Blood Count",
            "lab_origin": {"lab_name": "Asiri Lab"},
            "test_date": "2026-03-14",
            "source": "upload",
            "abnormal_count": 0,
            "is_ai_analyzed": True,
            "original_file_name": "cbc.pdf",
            "original_file_size_bytes": 12,
            "original_file_ext": ".pdf",
            "created_at": now_iso,
            "deleted_at": None,
            "biomarkers": common_bio,
            "analysis": {"ai_summary": "SECRET_AI_ANALYSIS"},
            "snapshot": {"raw_ocr": "SECRET_OCR_SNAPSHOT"},
        }
    )
    test_db.col(COL_REPORTS).insert_one(
        {
            "_id": REPORT_2,
            "profile_id": PROFILE_ID,
            "report_type": "Lipid Profile",
            "laboratory_name": "Nawaloka Lab",
            "test_date": "2026-03-20",
            "source": "lab_direct",
            "abnormal_count": 1,
            "original_file_name": "lipid.pdf",
            "original_file_ext": ".pdf",
            "created_at": now_iso,
            "deleted_at": None,
            "biomarkers": common_bio,
            "analysis": {"secret": True},
            "snapshot": {"secret": True},
        }
    )
    test_db.col(COL_REPORTS).insert_one(
        {
            "_id": REPORT_DELETED,
            "profile_id": PROFILE_ID,
            "report_type": "Deleted Report",
            "created_at": now_iso,
            "deleted_at": now_iso,
            "biomarkers": [],
        }
    )
    test_db.col(COL_REPORTS).insert_one(
        {
            "_id": REPORT_OLD,
            "profile_id": PROFILE_ID,
            "report_type": "Archived Report",
            "original_file_name": "old.pdf",
            "original_file_ext": ".pdf",
            "created_at": old_iso,
            "deleted_at": None,
            "biomarkers": common_bio,
        }
    )
    test_db.col(COL_REPORTS).insert_one(
        {
            "_id": REPORT_OTHER,
            "profile_id": OTHER_PROFILE_ID,
            "report_type": "Stranger Report",
            "created_at": now_iso,
            "deleted_at": None,
            "biomarkers": [],
        }
    )


@pytest.fixture()
def env(tmp_path: Path):
    now = datetime.now(timezone.utc)
    test_db = DatabaseManager(mongo_uri="", db_name="biolens_test")
    _seed_db(test_db, now)

    uploads_dir = tmp_path / "uploads"
    profile_dir = uploads_dir / PROFILE_ID
    profile_dir.mkdir(parents=True)
    (profile_dir / f"{REPORT_1}.pdf").write_bytes(b"%PDF-1.4 CBC")
    (profile_dir / f"{REPORT_OLD}.pdf").write_bytes(b"%PDF-1.4 OLD")

    test_blob = BlobService(connection_string="", local_uploads_dir=uploads_dir)
    test_settings = Settings(
        dev_mode=False,
        mongo_uri="",
        jwt_secret=TEST_JWT_SECRET,
        portal_session_secret=TEST_PORTAL_SECRET,
        portal_base_url="http://portal.test",
        dev_user_id=OWNER_ID,
        dev_profile_id=PROFILE_ID,
        local_uploads_dir=uploads_dir,
    )
    rate_limiter.reset_all()

    with (
        patch("app.main.db", test_db),
        patch("app.main.settings", test_settings),
        patch("app.main.blob_service", test_blob),
        patch("app.auth.settings", test_settings),
        patch("app.routers.doctor_share.db", test_db),
        patch("app.routers.doctor_share.settings", test_settings),
        patch("app.routers.doctor_share.blob_service", test_blob),
        patch("app.routers.portal.db", test_db),
        patch("app.routers.portal.blob_service", test_blob),
        patch("app.services.token_service.settings", test_settings),
    ):
        with TestClient(app) as client:
            yield client, test_db, test_blob, now


def _create_pass(client: TestClient, *, report_ids=None, hours=24, user_id=OWNER_ID, session_name="Cardio Visit"):
    res = client.post(
        "/doctor-share/passes",
        headers=_make_user_token(user_id),
        json={
            "profile_id": PROFILE_ID,
            "session_name": session_name,
            "shared_report_ids": report_ids if report_ids is not None else [REPORT_1, REPORT_2],
            "duration_config": {"mode": "custom", "value": hours, "unit": "Hours"},
        },
    )
    return res


def test_health_ready_and_indexes_no_ttl(env):
    client, test_db, _, _ = env
    health = client.get("/health")
    assert health.status_code == 200
    assert health.json() == {
        "status": "ok",
        "service": "doctor-share-service",
        "db_backend": "memory",
        "blob_backend": "local_fallback",
        "dev_mode": False,
    }
    assert client.get("/ready").status_code == 200

    idx_info = test_db.col(COL_GRANTS).index_information()
    assert IDX_GRANTS_TOKEN_HASH in idx_info
    assert idx_info[IDX_GRANTS_TOKEN_HASH]["unique"] is True
    for meta in idx_info.values():
        assert "expireAfterSeconds" not in meta


def test_auth_required_when_dev_mode_false(env):
    client, _, _, _ = env
    assert client.get(f"/doctor-share/reports?profile_id={PROFILE_ID}").status_code == 401
    assert (
        client.get(
            f"/doctor-share/reports?profile_id={PROFILE_ID}",
            headers={"Authorization": "Bearer invalid.jwt.value"},
        ).status_code
        == 401
    )


def test_rbac_rule_1_and_report_listing(env):
    client, _, _, _ = env
    # Owner allowed; deleted report excluded; header profile_id works.
    res = client.get(
        "/doctor-share/reports",
        headers={**_make_user_token(OWNER_ID), "X-BioLens-Profile-Id": PROFILE_ID},
    )
    assert res.status_code == 200
    ids = {r["id"] for r in res.json()["reports"]}
    assert ids == {REPORT_1, REPORT_2, REPORT_OLD}
    assert REPORT_DELETED not in ids

    # Privileged delegate allowed.
    priv_res = client.get(
        f"/doctor-share/reports?profile_id={PROFILE_ID}",
        headers=_make_user_token(PRIV_DELEGATE_ID),
    )
    assert priv_res.status_code == 200
    assert _create_pass(client, user_id=PRIV_DELEGATE_ID).status_code == 201

    # View-only delegate and stranger blocked with 403.
    assert (
        client.get(
            f"/doctor-share/reports?profile_id={PROFILE_ID}",
            headers=_make_user_token(VIEW_DELEGATE_ID),
        ).status_code
        == 403
    )
    assert _create_pass(client, user_id=VIEW_DELEGATE_ID).status_code == 403
    assert _create_pass(client, user_id=STRANGER_ID).status_code == 403


def test_create_pass_hashes_only_and_validates_inputs(env):
    client, test_db, _, _ = env
    res = _create_pass(client, report_ids=[REPORT_1, REPORT_2], hours=48)
    assert res.status_code == 201
    data = res.json()
    raw_token = data["token"]
    raw_code = data["access_code"]
    grant_id = data["grant"]["id"]

    assert re.fullmatch(r"[A-Za-z0-9]{32}", raw_token)
    assert re.fullmatch(r"[A-Z0-9]{4}-[A-Z0-9]{4}", raw_code)
    assert all(ch in ACCESS_CODE_CHARSET for ch in raw_code.replace("-", ""))
    assert data["share_url"] == f"http://portal.test/dr/{raw_token}"
    assert data["short_url"] == f"http://portal.test/dr/{raw_token}"
    assert data["grant"]["status"] == "active"

    stored = test_db.col(COL_GRANTS).find_one({"_id": grant_id})
    expected_token_hash = hashlib.sha256(raw_token.encode()).hexdigest()
    expected_code_hash = hashlib.sha256(raw_code.replace("-", "").encode()).hexdigest()
    assert stored["access_token_hash"] == expected_token_hash
    assert stored["otp_hash"] == expected_code_hash
    assert "access_code_hash" not in stored
    assert raw_token not in str(stored)
    assert raw_code not in str(stored)
    assert len(stored["access_token_hash"]) == 64

    # Validation: >30 days, deleted report, foreign report.
    too_long = client.post(
        "/doctor-share/passes",
        headers=_make_user_token(OWNER_ID),
        json={
            "profile_id": PROFILE_ID,
            "shared_report_ids": [REPORT_1],
            "duration_config": {"mode": "custom", "value": 31, "unit": "Days"},
        },
    )
    assert too_long.status_code == 400
    assert too_long.json()["error"] == "invalid_duration"

    bad_report = _create_pass(client, report_ids=[REPORT_DELETED])
    assert bad_report.status_code == 400
    assert bad_report.json()["error"] == "invalid_reports"

    foreign_report = _create_pass(client, report_ids=[REPORT_OTHER])
    assert foreign_report.status_code == 400
    assert foreign_report.json()["error"] == "invalid_reports"


def test_list_patch_revoke_reactivate_pass(env):
    client, _, _, _ = env
    created = _create_pass(client, hours=2).json()
    grant_id = created["grant"]["id"]
    orig_expires = created["grant"]["expires_at"]

    listed = client.get(f"/doctor-share/passes?profile_id={PROFILE_ID}", headers=_make_user_token(OWNER_ID))
    assert listed.status_code == 200
    assert len(listed.json()["passes"]) == 1

    patched = client.patch(
        f"/doctor-share/passes/{grant_id}",
        headers=_make_user_token(OWNER_ID),
        json={
            "session_name": "Updated Visit",
            "duration_config": {"mode": "preset", "value": 7, "unit": "Days"},
        },
    )
    assert patched.status_code == 200
    assert patched.json()["grant"]["session_name"] == "Updated Visit"
    assert patched.json()["grant"]["expires_at"] > orig_expires

    revoked = client.post(f"/doctor-share/passes/{grant_id}/revoke", headers=_make_user_token(OWNER_ID))
    assert revoked.status_code == 200
    assert revoked.json()["grant"]["is_revoked"] is True
    assert revoked.json()["grant"]["revoked_by"] == "patient"
    assert revoked.json()["grant"]["status"] == "revoked"

    reactivated = client.post(
        f"/doctor-share/passes/{grant_id}/reactivate",
        headers=_make_user_token(OWNER_ID),
        json={"duration_config": {"mode": "preset", "value": 1, "unit": "Days"}},
    )
    assert reactivated.status_code == 200
    assert reactivated.json()["grant"]["is_revoked"] is False
    assert reactivated.json()["grant"]["status"] == "active"


def test_grace_window_two_devices_then_otp_and_rate_limit(env):
    client, test_db, _, now = env
    created = _create_pass(client, report_ids=[REPORT_1]).json()
    token = created["token"]
    code = created["access_code"]
    grant_id = created["grant"]["id"]

    # Device 1 within 10-min grace window: no code needed.
    d1 = client.post("/portal/access", json={"token": token}, headers={"X-Forwarded-For": "10.0.0.1"})
    assert d1.status_code == 200
    bundle = d1.json()["bundle"]
    assert bundle["status"] == "active"
    assert bundle["patient"]["full_name"] == "Kamal Silva"
    assert bundle["patient"]["weight"] == "68 kg"
    # Rule 3 & PII guard: zero AI/OCR/private user fields leaked.
    raw_text = d1.text
    for forbidden in ("SECRET_AI_ANALYSIS", "SECRET_OCR_SNAPSHOT", "kamal@secret.example", "$2b$12", "199012345678", "+94771234567", "1990-05-14"):
        assert forbidden not in raw_text

    # Device 2 (different IP & User-Agent) STILL within 10-min grace window: no code needed.
    d2 = client.post(
        "/portal/access",
        json={"token": token},
        headers={"X-Forwarded-For": "10.0.0.2", "User-Agent": "SecondDevice/1.0"},
    )
    assert d2.status_code == 200
    assert d2.json()["bundle"]["status"] == "active"

    # Age grant past 10-minute grace window.
    past_created = format_utc(now - timedelta(minutes=11))
    test_db.col(COL_GRANTS).update_one({"_id": grant_id}, {"$set": {"created_at": past_created}})

    # Missing access code -> 403 access_code_required with session_name & patient_name.
    req_code = client.post("/portal/access", json={"token": token}, headers={"X-Forwarded-For": "10.0.0.3"})
    assert req_code.status_code == 403
    assert req_code.json()["error"] == "access_code_required"
    assert req_code.json()["details"] == {"session_name": "Cardio Visit", "patient_name": "Kamal Silva"}

    # 5 failed attempts -> 401 with decrementing remaining_attempts, 6th -> 429 rate_limited.
    for expected_remaining in (4, 3, 2, 1, 0):
        bad = client.post(
            "/portal/access",
            json={"token": token, "access_code": "ZZZZ-ZZZZ"},
            headers={"X-Forwarded-For": "10.0.0.3"},
        )
        assert bad.status_code == 401
        assert bad.json()["error"] == "invalid_access_code"
        assert bad.json()["details"]["remaining_attempts"] == expected_remaining

    limited = client.post(
        "/portal/access",
        json={"token": token, "access_code": code},
        headers={"X-Forwarded-For": "10.0.0.3"},
    )
    assert limited.status_code == 429
    assert limited.json()["error"] == "rate_limited"
    rate_audit = test_db.col(COL_AUDIT_LOGS).find_one({"grant_id": grant_id, "action_type": "PORTAL_RATE_LIMITED"})
    assert rate_audit is not None

    # Different IP with valid code (normalized without hyphen/lowercase) succeeds.
    ok = client.post(
        "/portal/access",
        json={"token": token, "access_code": code.replace("-", "").lower()},
        headers={"X-Forwarded-For": "10.0.0.4"},
    )
    assert ok.status_code == 200
    assert ok.json()["bundle"]["status"] == "active"


def test_auto_lock_sync_unlock_and_file_streaming(env):
    client, test_db, _, now = env
    created = _create_pass(client, report_ids=[REPORT_1, REPORT_OLD]).json()
    token = created["token"]
    code = created["access_code"]
    grant_id = created["grant"]["id"]

    # First access gives session token.
    access = client.post("/portal/access", json={"token": token}).json()
    session_token = access["device_session_token"]

    # Inline PDF streaming succeeds & logs PDF_VIEWED with no-store header.
    inline_res = client.get(
        f"/portal/sessions/{grant_id}/reports/{REPORT_1}/file?disposition=inline",
        headers={"Authorization": f"Bearer {session_token}"},
    )
    assert inline_res.status_code == 200
    assert inline_res.content == b"%PDF-1.4 CBC"
    assert inline_res.headers["cache-control"] == "no-store, max-age=0"
    assert inline_res.headers["content-disposition"].startswith("inline;")

    # Attachment streaming logs PDF_DOWNLOADED.
    dl_res = client.get(
        f"/portal/sessions/{grant_id}/reports/{REPORT_1}/file?disposition=attachment",
        headers={"Authorization": f"Bearer {session_token}"},
    )
    assert dl_res.status_code == 200
    assert dl_res.headers["content-disposition"].startswith("attachment;")

    # Cross-grant report ID returns 403 forbidden.
    assert (
        client.get(
            f"/portal/sessions/{grant_id}/reports/{REPORT_2}/file",
            headers={"Authorization": f"Bearer {session_token}"},
        ).status_code
        == 403
    )

    # Forged portal JWT returns 401; valid token for another grant returns 403.
    forged_jwt = jwt.encode(
        {"grant_id": grant_id, "profile_id": PROFILE_ID, "scope": "doctor_portal", "unlocked_at": format_utc(now)},
        "wrong-secret-key-at-least-32-bytes-long",
        algorithm="HS256",
    )
    assert (
        client.get(
            f"/portal/sessions/{grant_id}/reports/{REPORT_1}/file",
            headers={"Authorization": f"Bearer {forged_jwt}"},
        ).status_code
        == 401
    )
    other_pass = _create_pass(client, report_ids=[REPORT_2], session_name="Other Visit").json()
    other_session = client.post("/portal/access", json={"token": other_pass["token"]}).json()["device_session_token"]
    assert (
        client.get(
            f"/portal/sessions/{grant_id}/reports/{REPORT_1}/file",
            headers={"Authorization": f"Bearer {other_session}"},
        ).status_code
        == 403
    )

    # Report older than 90 days returns 410 original_file_archived.
    old_res = client.get(
        f"/portal/sessions/{grant_id}/reports/{REPORT_OLD}/file",
        headers={"Authorization": f"Bearer {session_token}"},
    )
    assert old_res.status_code == 410
    assert old_res.json()["error"] == "original_file_archived"

    # Simulate ongoing session past 10-minute unlock window -> locked_otp_required & reports=[].
    old_unlock = jwt.encode(
        {
            "grant_id": grant_id,
            "profile_id": PROFILE_ID,
            "scope": "doctor_portal",
            "unlocked_at": format_utc(now - timedelta(minutes=15)),
            "iat": int((now - timedelta(minutes=15)).timestamp()),
        },
        TEST_PORTAL_SECRET,
        algorithm="HS256",
    )
    test_db.col(COL_GRANTS).update_one(
        {"_id": grant_id},
        {"$set": {"created_at": format_utc(now - timedelta(minutes=30))}},
    )

    sync_locked = client.post(
        "/portal/sessions/sync",
        json={"sessions": [{"grant_id": grant_id, "device_session_token": old_unlock}]},
    )
    assert sync_locked.status_code == 200
    locked_bundle = sync_locked.json()["bundles"][0]
    assert locked_bundle["status"] == "locked_otp_required"
    assert locked_bundle["requires_unlock"] is True
    assert locked_bundle["reports"] == []

    # File access while locked -> 403 session_locked.
    locked_file = client.get(
        f"/portal/sessions/{grant_id}/reports/{REPORT_1}/file",
        headers={"Authorization": f"Bearer {old_unlock}"},
    )
    assert locked_file.status_code == 403
    assert locked_file.json()["error"] == "session_locked"

    # Unlock restores active status and full reports list.
    unlocked = client.post(
        f"/portal/sessions/{grant_id}/unlock",
        headers={"Authorization": f"Bearer {old_unlock}"},
        json={"access_code": code},
    )
    assert unlocked.status_code == 200
    assert unlocked.json()["bundle"]["status"] == "active"
    assert len(unlocked.json()["bundle"]["reports"]) == 2
    old_rep_meta = next(r["original_file"] for r in unlocked.json()["bundle"]["reports"] if r["id"] == REPORT_OLD)
    assert old_rep_meta["archived_after_retention"] is True
    assert old_rep_meta["available"] is False

    # Audit log actions recorded.
    actions = {d["action_type"] for d in test_db.col(COL_AUDIT_LOGS).find({"grant_id": grant_id})}
    assert {"PDF_VIEWED", "PDF_DOWNLOADED", "SESSION_UNLOCKED"}.issubset(actions)
    for log_doc in test_db.col(COL_AUDIT_LOGS).find({"grant_id": grant_id}):
        assert log_doc["event_category"] == EVENT_CATEGORY_DOCTOR_ACCESS
        assert "ip_address" in log_doc["actor_metadata"]


def test_extension_workflow_and_notifications(env):
    client, test_db, _, now = env
    created = _create_pass(client, report_ids=[REPORT_1], hours=2).json()
    token = created["token"]
    grant_id = created["grant"]["id"]
    session_token = client.post("/portal/access", json={"token": token}).json()["device_session_token"]

    # Expire the grant; extension request must still be allowed on expired grants.
    test_db.col(COL_GRANTS).update_one(
        {"_id": grant_id},
        {"$set": {"expires_at": format_utc(now - timedelta(minutes=5))}},
    )
    ext = client.post(
        f"/portal/sessions/{grant_id}/request-extension",
        headers={"Authorization": f"Bearer {session_token}"},
        json={"duration_value": 40, "duration_unit": "Days", "note": "Need follow-up review"},
    )
    assert ext.status_code == 200
    assert ext.json()["extension_request"]["status"] == "pending"

    # Unread highlighted doctorQr notification created.
    notifs = client.get("/doctor-share/notifications", headers=_make_user_token(OWNER_ID)).json()["notifications"]
    assert len(notifs) == 1
    assert notifs[0]["type"] == NOTIFICATION_TYPE_DOCTOR_QR
    assert notifs[0]["is_read"] is False
    assert notifs[0]["is_highlighted"] is True
    assert notifs[0]["requires_action"] is True

    # Mark read, then ignore -> must create a new unread highlighted notification.
    read_res = client.patch(
        f"/doctor-share/notifications/{notifs[0]['id']}/read",
        headers=_make_user_token(OWNER_ID),
    )
    assert read_res.status_code == 200
    assert read_res.json() == {"updated": True}

    ignored = client.post(
        f"/doctor-share/passes/{grant_id}/extension/respond",
        headers=_make_user_token(OWNER_ID),
        json={"action": "ignore"},
    )
    assert ignored.status_code == 200
    assert ignored.json()["grant"]["extension_request"]["status"] == "ignored"
    notifs_after_ignore = client.get("/doctor-share/notifications", headers=_make_user_token(OWNER_ID)).json()[
        "notifications"
    ]
    assert any(not n["is_read"] and n["is_highlighted"] and n["requires_action"] for n in notifs_after_ignore)

    # Approve caps expires_at at 30 days from now and clears highlights.
    approved = client.post(
        f"/doctor-share/passes/{grant_id}/extension/respond",
        headers=_make_user_token(OWNER_ID),
        json={"action": "approve"},
    )
    assert approved.status_code == 200
    assert approved.json()["grant"]["extension_request"]["status"] == "approved"
    new_exp = datetime.fromisoformat(approved.json()["grant"]["expires_at"].replace("Z", "+00:00"))
    assert new_exp <= datetime.now(timezone.utc) + timedelta(days=30, seconds=5)
    for n in test_db.col(COL_NOTIFICATIONS).find({"grant_id": grant_id}):
        assert n["is_highlighted"] is False
        assert n["requires_action"] is False

    # Decline clears highlight.
    client.post(
        f"/portal/sessions/{grant_id}/request-extension",
        headers={"Authorization": f"Bearer {session_token}"},
        json={"duration_value": 2, "duration_unit": "Hours"},
    )
    declined = client.post(
        f"/doctor-share/passes/{grant_id}/extension/respond",
        headers=_make_user_token(OWNER_ID),
        json={"action": "decline"},
    )
    assert declined.status_code == 200
    assert declined.json()["grant"]["extension_request"]["status"] == "declined"
    for n in test_db.col(COL_NOTIFICATIONS).find({"grant_id": grant_id}):
        assert n["is_highlighted"] is False


def test_doctor_remove_sync_and_revoked_errors(env):
    client, _, _, _ = env
    created = _create_pass(client, report_ids=[REPORT_1]).json()
    token = created["token"]
    grant_id = created["grant"]["id"]
    session_token = client.post("/portal/access", json={"token": token}).json()["device_session_token"]

    removed = client.post(
        f"/portal/sessions/{grant_id}/remove",
        headers={"Authorization": f"Bearer {session_token}"},
    )
    assert removed.status_code == 200
    assert removed.json()["status"] == "removed_by_doctor"

    # Sync reflects removed_by_doctor with reports=[].
    sync = client.post(
        "/portal/sessions/sync",
        json={"sessions": [{"grant_id": grant_id, "device_session_token": session_token}]},
    )
    assert sync.status_code == 200
    bundle = sync.json()["bundles"][0]
    assert bundle["status"] == "removed_by_doctor"
    assert bundle["reports"] == []

    # Patient list shows removed_by_doctor.
    passes = client.get(f"/doctor-share/passes?profile_id={PROFILE_ID}", headers=_make_user_token(OWNER_ID)).json()[
        "passes"
    ]
    assert passes[0]["status"] == "removed_by_doctor"
    assert passes[0]["revoked_by"] == "doctor"

    # Re-access and file stream return 410 grant_revoked with reason=removed_by_doctor and no-store header.
    reaccess = client.post("/portal/access", json={"token": token})
    assert reaccess.status_code == 410
    assert reaccess.json()["error"] == "grant_revoked"
    assert reaccess.json()["details"]["reason"] == "removed_by_doctor"

    file_after = client.get(
        f"/portal/sessions/{grant_id}/reports/{REPORT_1}/file",
        headers={"Authorization": f"Bearer {session_token}"},
    )
    assert file_after.status_code == 410
    assert file_after.json()["error"] == "grant_revoked"
    assert file_after.headers["cache-control"] == "no-store, max-age=0"

    ext_after = client.post(
        f"/portal/sessions/{grant_id}/request-extension",
        headers={"Authorization": f"Bearer {session_token}"},
        json={"duration_value": 1, "duration_unit": "Hours"},
    )
    assert ext_after.status_code == 410
    assert ext_after.json()["error"] == "grant_revoked"

    # Patient-revoked pass cannot be overwritten to revoked_by="doctor".
    p2 = _create_pass(client, report_ids=[REPORT_1], session_name="Patient Revoked").json()
    p2_id = p2["grant"]["id"]
    p2_session = client.post("/portal/access", json={"token": p2["token"]}).json()["device_session_token"]
    client.post(f"/doctor-share/passes/{p2_id}/revoke", headers=_make_user_token(OWNER_ID))
    overwrite_attempt = client.post(
        f"/portal/sessions/{p2_id}/remove",
        headers={"Authorization": f"Bearer {p2_session}"},
    )
    assert overwrite_attempt.status_code == 410
    assert overwrite_attempt.json()["error"] == "grant_revoked"
    assert overwrite_attempt.json()["details"]["reason"] == "revoked_by_patient"

    # Doctor removal emits a non-highlighted pass_removed_by_doctor notification.
    notifs = client.get("/doctor-share/notifications", headers=_make_user_token(OWNER_ID)).json()["notifications"]
    assert any(
        n["grant_id"] == grant_id
        and n["action_type"] == "pass_removed_by_doctor"
        and n["is_highlighted"] is False
        for n in notifs
    )


def test_atlas_report_shape_and_legacy_redaction_counts_excluded(env, tmp_path: Path):
    client, test_db, _, now = env
    atlas_rep_id = "rep_atlas_01"
    test_db.col(COL_REPORTS).insert_one(
        {
            "_id": atlas_rep_id,
            "profile_id": PROFILE_ID,
            "report_type": "HbA1c Panel",
            "lab_origin": {"lab_name": "Lanka Hospitals"},
            "original_file": {
                "filename": "hba1c_atlas.pdf",
                "mime_type": "application/pdf",
                "size_bytes": 15,
                "blob_path": f"{PROFILE_ID}/{atlas_rep_id}.pdf",
            },
            "test_date": "2026-03-22",
            "source": "lab_direct",
            "abnormal_count": 0,
            "created_at": format_utc(now),
            "deleted_at": None,
            "biomarkers": [],
            "redaction_counts": {"PERSON": 3},
            "analysis": {"summary": "HIDDEN"},
            "snapshot": {"raw": "HIDDEN"},
        }
    )
    (tmp_path / "uploads" / PROFILE_ID / f"{atlas_rep_id}.pdf").write_bytes(b"%PDF-1.4 ATLAS!")

    reports = client.get(f"/doctor-share/reports?profile_id={PROFILE_ID}", headers=_make_user_token(OWNER_ID)).json()[
        "reports"
    ]
    atlas_summary = next(r for r in reports if r["id"] == atlas_rep_id)
    assert atlas_summary["laboratory_name"] == "Lanka Hospitals"
    assert atlas_summary["original_file_name"] == "hba1c_atlas.pdf"
    assert atlas_summary["has_original_file"] is True

    created = _create_pass(client, report_ids=[atlas_rep_id], session_name="Atlas Shape Test").json()
    access = client.post("/portal/access", json={"token": created["token"]})
    assert access.status_code == 200
    assert "redaction_counts" not in access.text
    assert "HIDDEN" not in access.text
    rep_bundle = access.json()["bundle"]["reports"][0]
    assert rep_bundle["laboratory_name"] == "Lanka Hospitals"
    assert rep_bundle["original_file"]["file_name"] == "hba1c_atlas.pdf"
    assert rep_bundle["original_file"]["content_type"] == "application/pdf"

    file_res = client.get(
        f"/portal/sessions/{created['grant']['id']}/reports/{atlas_rep_id}/file?disposition=inline",
        headers={"Authorization": f"Bearer {access.json()['device_session_token']}"},
    )
    assert file_res.status_code == 200
    assert file_res.headers["content-type"] == "application/pdf"
    assert "hba1c_atlas.pdf" in file_res.headers["content-disposition"]


def test_ensure_indexes_resilient_to_operation_failure():
    from pymongo.errors import OperationFailure

    class _ConflictingCollection:
        name = "temporary_access_grants"

        def index_information(self):
            return {}

        def create_index(self, keys, **kwargs):
            raise OperationFailure("Index already exists with different options", code=85)

    test_db = DatabaseManager(mongo_uri="", db_name="biolens_test_idx")
    # Should log a warning and return cleanly without raising.
    test_db._ensure_index_safe(_ConflictingCollection(), [("access_token_hash", 1)], unique=True, name="idx_grants_token_hash")

    # Pre-existing reversed/non-unique Atlas index should also be skipped without error.
    col = test_db.col(COL_GRANTS)
    col.indexes[IDX_GRANTS_TOKEN_HASH] = {"keys": [("access_token_hash", 1)], "unique": False}
    test_db.ensure_indexes()
    assert col.indexes[IDX_GRANTS_TOKEN_HASH]["unique"] is False
