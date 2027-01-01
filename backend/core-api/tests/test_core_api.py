"""Unit and API smoke tests for the unified BioLens Core API."""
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


class FakeCoreRepository(AdminRepository):
    """In-memory repository double for fast, isolated core-api unit tests."""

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
            "grant_1": {"_id": "grant_1", "profile_id": "prof_1", "is_revoked": False}
        }
        self.audit_logs: list[dict[str, Any]] = []
        self.platform_config: dict[str, Any] = {}

    def find_user_by_id(self, user_id: str) -> dict[str, Any] | None:
        user = self.users.get(user_id)
        if not user:
            return None
        return serialize_doc({k: v for k, v in user.items() if k != "password_hash"})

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

    def list_catalog(self) -> list[dict[str, Any]]:
        return [serialize_doc(item) or {} for item in self.catalog.values()]

    def insert_audit_log(self, doc: dict[str, Any]) -> dict[str, Any]:
        self.audit_logs.insert(0, doc)
        return serialize_doc(doc) or {}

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
def fake_repo() -> FakeCoreRepository:
    return FakeCoreRepository()


@pytest.fixture()
def client(fake_repo: FakeCoreRepository) -> TestClient:
    app.dependency_overrides[get_admin_repository] = lambda: fake_repo
    app.dependency_overrides[get_settings] = lambda: TEST_SETTINGS
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()


@pytest.fixture()
def admin_headers(fake_repo: FakeCoreRepository) -> dict[str, str]:
    token = create_admin_token(fake_repo.users["admin_1"], settings=TEST_SETTINGS)
    return {"Authorization": f"Bearer {token}"}


def test_core_api_health_boots_cleanly(client: TestClient) -> None:
    resp = client.get("/health")
    assert resp.status_code == 200
    assert resp.json()["service"] == "biolens-core-api"


@pytest.mark.parametrize(
    ("path", "expected_module"),
    [
        ("/api/v1/auth/status", "auth"),
        ("/api/v1/family/status", "family"),
        ("/api/v1/doctor-share/status", "doctor_share"),
        ("/api/v1/chat/status", "ai_chat"),
        ("/api/v1/goals/status", "health_goals"),
        ("/api/v1/trends/status", "trends"),
        ("/api/v1/labs/status", "lab_portal"),
    ],
)
def test_all_team_module_routers_are_mounted(
    client: TestClient, path: str, expected_module: str
) -> None:
    resp = client.get(path)
    assert resp.status_code == 200
    assert resp.json()["module"] == expected_module


def test_admin_rbac_and_self_lockout_guard(
    client: TestClient, admin_headers: dict[str, str]
) -> None:
    assert client.get("/api/v1/admin/users").status_code == 401

    patient_token = jwt.encode(
        {"sub": "patient_1", "role": "patient", "exp": datetime(2099, 1, 1, tzinfo=timezone.utc)},
        TEST_SETTINGS.jwt_secret,
        algorithm="HS256",
    )
    assert (
        client.get(
            "/api/v1/admin/users", headers={"Authorization": f"Bearer {patient_token}"}
        ).status_code
        == 403
    )

    self_disable = client.patch(
        "/api/v1/admin/users/admin_1/status",
        headers=admin_headers,
        json={"status": "disabled", "reason": "Testing self-lockout protection"},
    )
    assert self_disable.status_code == 400
    assert self_disable.json()["error"] == "self_lockout_prevented"


def test_csv_formula_injection_is_neutralized() -> None:
    assert sanitize_csv_cell("=CMD|calc") == "'=CMD|calc"
    csv_out = build_audit_logs_csv(
        [{"_id": "a1", "timestamp": "2026-12-28T00:00:00Z", "summary": "=HYPERLINK(\"bad\")"}]
    )
    assert "'=HYPERLINK" in csv_out
