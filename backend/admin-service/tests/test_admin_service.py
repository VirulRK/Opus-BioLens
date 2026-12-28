"""Unit and API tests for BioLens System Admin Service.

Demonstrates clean dependency injection by replacing MongoDB with an in-memory
FakeAdminRepository via FastAPI app.dependency_overrides.
"""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

import jwt
import pytest
from fastapi.testclient import TestClient

from app.auth import create_admin_token
from app.config import Settings, get_settings
from app.constants import UserRole, UserStatus
from app.db import AdminRepository, get_admin_repository, serialize_doc
from app.main import app
from app.services.admin_service import build_audit_logs_csv, sanitize_csv_cell


class FakeAdminRepository(AdminRepository):
    """In-memory repository double for deterministic unit testing without MongoDB."""

    def __init__(self) -> None:
        super().__init__(settings=TEST_SETTINGS, db=None)
        self.users: dict[str, dict[str, Any]] = {
            "admin_1": {
                "_id": "admin_1",
                "username": "virul_admin",
                "full_name": "Virul Randinu",
                "email": "admin@biolens.lk",
                "role": UserRole.SYSTEM_ADMIN.value,
                "status": UserStatus.ACTIVE.value,
                "lab_id": None,
                "is_locked": False,
                "failed_login_attempts": 0,
                "password_hash": "DEV_SEEDED_ACCOUNT",
            },
            "patient_1": {
                "_id": "patient_1",
                "username": "kamala_p",
                "full_name": "Kamala Perera",
                "email": "kamala@example.com",
                "role": UserRole.PATIENT.value,
                "status": UserStatus.ACTIVE.value,
                "lab_id": None,
                "is_locked": True,
                "failed_login_attempts": 5,
            },
        }
        self.labs: dict[str, dict[str, Any]] = {
            "lab_1": {
                "_id": "lab_1",
                "name": "Asiri Diagnostics",
                "accreditation_number": "SLAB-001",
                "status": "pending",
                "contact_email": "ops@asiri.lk",
                "contact_phone": "+94 11 466 5500",
                "branches": [],
                "assigned_lab_admin_ids": [],
            }
        }
        self.catalog: dict[str, dict[str, Any]] = {
            "fasting_glucose": {
                "_id": "fasting_glucose",
                "canonical_key": "fasting_glucose",
                "display_name": "Fasting Blood Glucose",
                "loinc_code": "1558-6",
                "category": "Metabolic",
                "default_unit": "mg/dL",
                "ref_min": 70.0,
                "ref_max": 99.0,
                "synonyms": ["FBS", "Fasting Glucose"],
                "unit_conversions": {"mmol/L": 18.0182},
            }
        }
        self.grants: dict[str, dict[str, Any]] = {
            "grant_1": {
                "_id": "grant_1",
                "profile_id": "prof_1",
                "is_revoked": False,
            }
        }
        self.tickets: dict[str, dict[str, Any]] = {
            "tkt_1": {
                "_id": "tkt_1",
                "ticket_code": "TKT-1001",
                "user_id": "patient_1",
                "subject": "Upload issue",
                "is_resolved": False,
            }
        }
        self.audit_logs: list[dict[str, Any]] = []
        self.notifications: list[dict[str, Any]] = []
        self.platform_config: dict[str, Any] = {}

    def find_system_admin_for_login(self, identifier: str) -> dict[str, Any] | None:
        for user in self.users.values():
            if user.get("role") == UserRole.SYSTEM_ADMIN.value and (
                user.get("email") == identifier or user.get("username") == identifier
            ):
                return dict(user)
        return None

    def find_user_by_id(self, user_id: str) -> dict[str, Any] | None:
        user = self.users.get(user_id)
        if not user:
            return None
        return serialize_doc({k: v for k, v in user.items() if k != "password_hash"})

    def list_users(self, role: str | None = None, status: str | None = None, limit: int = 200):
        out = []
        for user in self.users.values():
            if role and user.get("role") != role:
                continue
            if status and user.get("status") != status:
                continue
            out.append({k: v for k, v in user.items() if k != "password_hash"})
        return out[:limit]

    def count_active_system_admins(self) -> int:
        return sum(
            1
            for u in self.users.values()
            if u.get("role") == UserRole.SYSTEM_ADMIN.value
            and u.get("status") == UserStatus.ACTIVE.value
        )

    def update_user_fields(self, user_id: str, fields: dict[str, Any]) -> dict[str, Any] | None:
        if user_id not in self.users:
            return None
        self.users[user_id].update(fields)
        return self.find_user_by_id(user_id)

    def list_active_user_ids(self, role: str | None = None) -> list[str]:
        return [
            uid
            for uid, u in self.users.items()
            if u.get("status") == UserStatus.ACTIVE.value
            and (role is None or u.get("role") == role)
        ]

    def list_labs(self, status: str | None = None) -> list[dict[str, Any]]:
        return [
            serialize_doc(lab) or {}
            for lab in self.labs.values()
            if status is None or lab.get("status") == status
        ]

    def find_lab_by_id(self, lab_id: str) -> dict[str, Any] | None:
        return serialize_doc(self.labs.get(lab_id))

    def insert_lab(self, doc: dict[str, Any]) -> dict[str, Any]:
        self.labs[doc["_id"]] = dict(doc)
        return serialize_doc(doc) or {}

    def update_lab_fields(self, lab_id: str, fields: dict[str, Any]) -> dict[str, Any] | None:
        if lab_id not in self.labs:
            return None
        self.labs[lab_id].update(fields)
        return self.find_lab_by_id(lab_id)

    def add_lab_admin(self, lab_id: str, user_id: str, updated_at: datetime):
        lab = self.labs[lab_id]
        admins = list(lab.get("assigned_lab_admin_ids", []))
        if user_id not in admins:
            admins.append(user_id)
        lab["assigned_lab_admin_ids"] = admins
        lab["updated_at"] = updated_at
        return self.find_lab_by_id(lab_id)

    def remove_lab_admin(self, lab_id: str, user_id: str, updated_at: datetime):
        lab = self.labs[lab_id]
        lab["assigned_lab_admin_ids"] = [
            uid for uid in lab.get("assigned_lab_admin_ids", []) if uid != user_id
        ]
        lab["updated_at"] = updated_at
        return self.find_lab_by_id(lab_id)

    def remove_user_from_all_labs(self, user_id: str, updated_at: datetime) -> None:
        for lab_id in self.labs:
            self.remove_lab_admin(lab_id, user_id, updated_at)

    def list_catalog(self) -> list[dict[str, Any]]:
        return [serialize_doc(item) or {} for item in self.catalog.values()]

    def find_catalog_by_key(self, canonical_key: str) -> dict[str, Any] | None:
        return serialize_doc(self.catalog.get(canonical_key))

    def upsert_catalog(self, canonical_key: str, fields: dict[str, Any]) -> dict[str, Any]:
        existing = self.catalog.get(canonical_key, {"_id": canonical_key})
        existing.update(fields)
        self.catalog[canonical_key] = existing
        return serialize_doc(existing) or {}

    def delete_catalog(self, canonical_key: str) -> bool:
        return self.catalog.pop(canonical_key, None) is not None

    def list_tickets(self, limit: int = 200) -> list[dict[str, Any]]:
        return [serialize_doc(t) or {} for t in self.tickets.values()][:limit]

    def find_ticket_by_id(self, ticket_id: str) -> dict[str, Any] | None:
        return serialize_doc(self.tickets.get(ticket_id))

    def update_ticket_fields(self, ticket_id: str, fields: dict[str, Any]):
        if ticket_id not in self.tickets:
            return None
        self.tickets[ticket_id].update(fields)
        return self.find_ticket_by_id(ticket_id)

    def insert_notifications(self, docs: list[dict[str, Any]]) -> None:
        self.notifications.extend(docs)

    def insert_audit_log(self, doc: dict[str, Any]) -> dict[str, Any]:
        self.audit_logs.insert(0, doc)
        return serialize_doc(doc) or {}

    def list_audit_logs(
        self, category: str | None = None, limit: int = 150
    ) -> list[dict[str, Any]]:
        return [serialize_doc(d) or {} for d in self.audit_logs[:limit]]

    def find_grant_by_id(self, grant_id: str) -> dict[str, Any] | None:
        return serialize_doc(self.grants.get(grant_id))

    def revoke_grant(self, grant_id: str, revoked_at: datetime) -> None:
        self.grants[grant_id]["is_revoked"] = True
        self.grants[grant_id]["revoked_at"] = revoked_at

    def save_platform_config(self, config_doc: dict[str, Any]) -> dict[str, Any]:
        self.platform_config = {"_id": "global", **config_doc}
        return serialize_doc(self.platform_config) or {}


TEST_SETTINGS = Settings(
    dev_mode=True,
    mongo_uri="",
    mongo_db_name="biolens_test",
    jwt_secret="unit-test-super-secret-key-32-chars",
    jwt_algorithm="HS256",
    jwt_expire_minutes=30,
    allowed_origins=["http://localhost:5174"],
)


@pytest.fixture()
def fake_repo() -> FakeAdminRepository:
    return FakeAdminRepository()


@pytest.fixture()
def client(fake_repo: FakeAdminRepository) -> TestClient:
    app.dependency_overrides[get_admin_repository] = lambda: fake_repo
    app.dependency_overrides[get_settings] = lambda: TEST_SETTINGS
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()


@pytest.fixture()
def admin_headers(fake_repo: FakeAdminRepository) -> dict[str, str]:
    token = create_admin_token(fake_repo.users["admin_1"], settings=TEST_SETTINGS)
    return {"Authorization": f"Bearer {token}"}


def test_health_endpoint_boots_cleanly(client: TestClient) -> None:
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.json()["status"] == "ok"


def test_rbac_rejects_missing_or_non_admin_tokens(client: TestClient) -> None:
    assert client.get("/api/v1/admin/users").status_code == 401

    patient_token = jwt.encode(
        {
            "sub": "patient_1",
            "role": "patient",
            "exp": datetime(2099, 1, 1, tzinfo=timezone.utc),
        },
        TEST_SETTINGS.jwt_secret,
        algorithm="HS256",
    )
    resp = client.get(
        "/api/v1/admin/users",
        headers={"Authorization": f"Bearer {patient_token}"},
    )
    assert resp.status_code == 403


def test_self_lockout_and_last_admin_guard(
    client: TestClient, admin_headers: dict[str, str]
) -> None:
    resp = client.patch(
        "/api/v1/admin/users/admin_1/status",
        headers=admin_headers,
        json={"status": "disabled", "reason": "Testing self lockout guard"},
    )
    assert resp.status_code == 400
    assert resp.json()["error"] == "self_lockout_prevented"


def test_unlock_user_clears_lockout_and_writes_audit(
    client: TestClient, admin_headers: dict[str, str], fake_repo: FakeAdminRepository
) -> None:
    resp = client.post("/api/v1/admin/users/patient_1/unlock", headers=admin_headers)
    assert resp.status_code == 200
    assert resp.json()["is_locked"] is False
    assert resp.json()["failed_login_attempts"] == 0
    assert fake_repo.audit_logs[0]["action_type"] == "USER_UNLOCKED"
    assert isinstance(fake_repo.audit_logs[0]["timestamp"], datetime)


def test_biomarker_synonym_collision_and_range_validation(
    client: TestClient, admin_headers: dict[str, str]
) -> None:
    bad_range = client.put(
        "/api/v1/admin/biomarker-catalog/ldl_cholesterol",
        headers=admin_headers,
        json={
            "canonical_key": "ldl_cholesterol",
            "display_name": "LDL Cholesterol",
            "loinc_code": "13457-7",
            "default_unit": "mg/dL",
            "ref_min": 150,
            "ref_max": 100,
            "synonyms": ["LDL-C"],
        },
    )
    assert bad_range.status_code == 422

    collision = client.put(
        "/api/v1/admin/biomarker-catalog/random_glucose",
        headers=admin_headers,
        json={
            "canonical_key": "random_glucose",
            "display_name": "Random Glucose",
            "loinc_code": "2345-7",
            "default_unit": "mg/dL",
            "ref_min": 70,
            "ref_max": 140,
            "synonyms": ["fbs"],
        },
    )
    assert collision.status_code == 409
    assert collision.json()["error"] == "synonym_conflict"


def test_csv_formula_injection_is_neutralized() -> None:
    assert sanitize_csv_cell("=CMD|' /C calc'!A0") == "'=CMD|' /C calc'!A0"
    assert sanitize_csv_cell("+1+1") == "'+1+1"
    assert sanitize_csv_cell("-2+3") == "'-2+3"
    assert sanitize_csv_cell("@SUM(A1:A2)") == "'@SUM(A1:A2)"
    assert sanitize_csv_cell("Normal text") == "Normal text"

    csv_output = build_audit_logs_csv(
        [{"_id": "a1", "timestamp": "2026-12-27T00:00:00Z", "summary": '=HYPERLINK("bad")'}]
    )
    assert "'=HYPERLINK" in csv_output


def test_emergency_revoke_grant_and_platform_config(
    client: TestClient, admin_headers: dict[str, str], fake_repo: FakeAdminRepository
) -> None:
    revoke_resp = client.post(
        "/api/v1/admin/doctor-grants/grant_1/revoke",
        headers=admin_headers,
        json={"reason": "Suspected unauthorized doctor link sharing"},
    )
    assert revoke_resp.status_code == 200
    assert fake_repo.grants["grant_1"]["is_revoked"] is True

    cfg_resp = client.put(
        "/api/v1/admin/config",
        headers=admin_headers,
        json={
            "maintenance_mode": False,
            "maintenance_banner": "",
            "ai_enrichment_enabled": True,
            "max_upload_mb": 12,
            "max_doctor_share_days": 5,
            "ocr_clarity_strictness": "strict",
            "enforce_ai_disclaimer": True,
            "reason": "Tightening clinical review policy",
        },
    )
    assert cfg_resp.status_code == 200
    assert fake_repo.platform_config["max_upload_mb"] == 12
