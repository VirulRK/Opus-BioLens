"""Unit and API tests for BioLens Auth and AI Health Chat (S1.5 — Raneesha)."""

from __future__ import annotations

from datetime import datetime, timedelta, timezone
from typing import Any

import httpx
import jwt
import pytest
from fastapi.testclient import TestClient

from app.config import Settings, get_settings
from app.constants import UserRole, UserStatus
from app.db import serialize_doc
from app.main import app
from app.repositories.auth_repository import AuthRepository, get_auth_repository
from app.repositories.chat_repository import ChatRepository, get_chat_repository
from app.security import create_access_token, hash_password, verify_password
from app.services.chat_service import (
    MEDICAL_DISCLAIMER,
    ChatService,
    detect_safety_flag,
    get_chat_service,
    sanitize_report_context,
)

TEST_SETTINGS = Settings(
    dev_mode=True,
    mongo_uri="",
    mongo_db_name="biolens_test",
    jwt_secret="unit-test-auth-chat-secret-key-32-chars",
    jwt_algorithm="HS256",
    jwt_expire_minutes=30,
    max_failed_login_attempts=3,
    ai_provider="mock",
    ai_api_key="",
    allowed_origins=["http://localhost:3000"],
)


class FakeAuthRepository(AuthRepository):
    """In-memory double for users and self profiles."""

    def __init__(self) -> None:
        super().__init__(settings=TEST_SETTINGS, db=None)
        self.users: dict[str, dict[str, Any]] = {}
        self.profiles: dict[str, dict[str, Any]] = {}

    def find_user_for_login(self, identifier: str) -> dict[str, Any] | None:
        for user in self.users.values():
            if user.get("email") == identifier or user.get("username") == identifier:
                return dict(user)
        return None

    def find_user_by_email(self, email: str) -> dict[str, Any] | None:
        for user in self.users.values():
            if user.get("email") == email:
                return serialize_doc({k: v for k, v in user.items() if k != "password_hash"})
        return None

    def find_user_by_username(self, username: str) -> dict[str, Any] | None:
        for user in self.users.values():
            if user.get("username") == username:
                return serialize_doc({k: v for k, v in user.items() if k != "password_hash"})
        return None

    def find_user_by_id(self, user_id: str) -> dict[str, Any] | None:
        user = self.users.get(user_id)
        if not user:
            return None
        return serialize_doc({k: v for k, v in user.items() if k != "password_hash"})

    def insert_user(self, doc: dict[str, Any]) -> dict[str, Any]:
        self.users[doc["_id"]] = dict(doc)
        return serialize_doc({k: v for k, v in doc.items() if k != "password_hash"}) or {}

    def delete_user(self, user_id: str) -> None:
        self.users.pop(user_id, None)

    def update_user_fields(self, user_id: str, fields: dict[str, Any]) -> dict[str, Any] | None:
        if user_id not in self.users:
            return None
        self.users[user_id].update(fields)
        return self.find_user_by_id(user_id)

    def find_profile_by_id(self, profile_id: str) -> dict[str, Any] | None:
        prof = self.profiles.get(profile_id)
        return serialize_doc(prof) if prof else None

    def insert_profile(self, doc: dict[str, Any]) -> dict[str, Any]:
        self.profiles[doc["_id"]] = dict(doc)
        return serialize_doc(doc) or {}


class FakeChatRepository(ChatRepository):
    """In-memory double for chat_sessions, reports, profiles, and profile_access."""

    def __init__(self, auth_repo: FakeAuthRepository) -> None:
        super().__init__(settings=TEST_SETTINGS, db=None)
        self._auth_repo = auth_repo
        self.reports: dict[str, dict[str, Any]] = {}
        self.sessions: dict[str, dict[str, Any]] = {}
        self.profile_access: list[dict[str, Any]] = []

    def find_profile_by_id(self, profile_id: str) -> dict[str, Any] | None:
        return self._auth_repo.find_profile_by_id(profile_id)

    def has_active_profile_access(self, profile_id: str, user_id: str) -> bool:
        return any(
            g["profile_id"] == profile_id
            and g["grantee_user_id"] == user_id
            and g["status"] == "active"
            for g in self.profile_access
        )

    def list_pii_free_reports(
        self,
        profile_id: str,
        report_ids: list[str] | None = None,
        limit: int = 5,
    ) -> list[dict[str, Any]]:
        matches = [
            r
            for r in self.reports.values()
            if r.get("profile_id") == profile_id and r.get("deleted_at") is None
        ]
        if report_ids:
            matches = [r for r in matches if r["_id"] in report_ids]
        matches.sort(key=lambda r: str(r.get("test_date") or ""), reverse=True)
        return [serialize_doc(r) or {} for r in matches[:limit]]

    def find_session_by_id(self, session_id: str) -> dict[str, Any] | None:
        doc = self.sessions.get(session_id)
        return serialize_doc(doc) if doc else None

    def list_sessions_by_profile(self, profile_id: str, limit: int = 50) -> list[dict[str, Any]]:
        matches = [s for s in self.sessions.values() if s.get("profile_id") == profile_id]
        matches.sort(key=lambda s: str(s.get("updated_at") or ""), reverse=True)
        return [serialize_doc(s) or {} for s in matches[:limit]]

    def insert_session(self, doc: dict[str, Any]) -> dict[str, Any]:
        self.sessions[doc["_id"]] = dict(doc)
        return serialize_doc(doc) or {}

    def append_messages(
        self,
        session_id: str,
        new_messages: list[dict[str, Any]],
        *,
        linked_report_ids: list[str],
        safety_flagged: bool,
        updated_at: datetime,
    ) -> dict[str, Any] | None:
        session = self.sessions.get(session_id)
        if not session:
            return None
        session["messages"].extend(new_messages)
        for rid in linked_report_ids:
            if rid not in session["linked_report_ids"]:
                session["linked_report_ids"].append(rid)
        if safety_flagged:
            session["safety_flagged"] = True
        session["updated_at"] = updated_at
        return serialize_doc(session)


@pytest.fixture()
def repos() -> tuple[FakeAuthRepository, FakeChatRepository]:
    auth_repo = FakeAuthRepository()
    chat_repo = FakeChatRepository(auth_repo)
    return auth_repo, chat_repo


@pytest.fixture()
def client(repos: tuple[FakeAuthRepository, FakeChatRepository]) -> TestClient:
    auth_repo, chat_repo = repos
    app.dependency_overrides[get_auth_repository] = lambda: auth_repo
    app.dependency_overrides[get_chat_repository] = lambda: chat_repo
    app.dependency_overrides[get_settings] = lambda: TEST_SETTINGS
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()


def _signup_sample_user(
    client: TestClient,
    *,
    full_name: str = "Raneesha Fernando",
    username: str = "raneesha_f",
    email: str = "raneesha@biolens.lk",
    password: str = "BioLens2027",
) -> dict[str, Any]:
    resp = client.post(
        "/api/v1/auth/signup",
        json={
            "full_name": full_name,
            "username": username,
            "email": email,
            "password": password,
            "age": 22,
            "sex": "Female",
        },
    )
    assert resp.status_code == 201, resp.text
    return resp.json()


# --- Password & Safety Helpers ---
def test_bcrypt_hashing_and_verification() -> None:
    hashed = hash_password("SecurePass123")
    assert hashed.startswith("$2")
    assert verify_password("SecurePass123", hashed) is True
    assert verify_password("WrongPass123", hashed) is False
    assert verify_password("SecurePass123", "DEV_SEEDED_ACCOUNT") is False


def test_safety_keyword_detection() -> None:
    assert detect_safety_flag("I have severe chest pain and shortness of breath") is True
    assert detect_safety_flag("What does my fasting glucose of 115 mean?") is False


def test_sanitize_report_context_strips_pii_fields() -> None:
    raw = [
        {
            "_id": "rep_1",
            "title": "FBC",
            "test_date": "2026-10-14",
            "user_id": "user_secret",
            "patient_name": "Should Never Leak",
            "nic": "200212345678",
            "patient_context": {"sex": "Male", "age_bracket": "20-29", "dob": "2002-01-01"},
            "biomarkers": [
                {
                    "name": "Fasting Glucose",
                    "value_raw": "115",
                    "value_numeric": 115,
                    "unit": "mg/dL",
                    "status": "high",
                    "raw_ocr_line": "NIC 200212345678",
                }
            ],
            "analysis": {"summary": "Slightly elevated glucose."},
        }
    ]
    cleaned = sanitize_report_context(raw)
    serialized = str(cleaned)
    assert "Should Never Leak" not in serialized
    assert "200212345678" not in serialized
    assert "user_secret" not in serialized
    assert "2002-01-01" not in serialized
    assert cleaned[0]["biomarkers"][0]["name"] == "Fasting Glucose"
    assert cleaned[0]["summary"] == "Slightly elevated glucose."


# --- Auth Endpoints ---
def test_signup_creates_user_self_profile_and_valid_jwt(
    client: TestClient, repos: tuple[FakeAuthRepository, FakeChatRepository]
) -> None:
    auth_repo, _ = repos
    data = _signup_sample_user(client)

    assert data["token_type"] == "bearer"
    assert data["user"]["email"] == "raneesha@biolens.lk"
    assert data["user"]["role"] == UserRole.PATIENT.value
    assert data["user"]["status"] == UserStatus.ACTIVE.value
    assert "password_hash" not in data["user"]
    assert data["profile"]["user_id"] == data["user"]["_id"]
    assert data["profile"]["is_dependent"] is False
    assert data["user"]["self_profile_id"] == data["profile"]["_id"]

    # Stored password must be bcrypt-hashed, never plaintext.
    stored_user = auth_repo.users[data["user"]["_id"]]
    assert stored_user["password_hash"].startswith("$2")
    assert stored_user["password_hash"] != "BioLens2027"

    # JWT decodes cleanly with matching sub and role.
    claims = jwt.decode(
        data["access_token"], TEST_SETTINGS.jwt_secret, algorithms=[TEST_SETTINGS.jwt_algorithm]
    )
    assert claims["sub"] == data["user"]["_id"]
    assert claims["self_profile_id"] == data["profile"]["_id"]


def test_signup_rejects_duplicates_and_weak_inputs(client: TestClient) -> None:
    _signup_sample_user(client)

    dup_email = client.post(
        "/api/v1/auth/signup",
        json={
            "full_name": "Another User",
            "username": "another_user",
            "email": "RANEESHA@biolens.lk",
            "password": "Password123",
        },
    )
    assert dup_email.status_code == 409
    assert dup_email.json()["error"] == "email_already_exists"

    dup_username = client.post(
        "/api/v1/auth/signup",
        json={
            "full_name": "Another User",
            "username": "raneesha_f",
            "email": "other@biolens.lk",
            "password": "Password123",
        },
    )
    assert dup_username.status_code == 409
    assert dup_username.json()["error"] == "username_already_exists"

    weak_pw = client.post(
        "/api/v1/auth/signup",
        json={
            "full_name": "Weak Pw",
            "username": "weak_pw_user",
            "email": "weak@biolens.lk",
            "password": "onlyletters",
        },
    )
    assert weak_pw.status_code == 422


def test_login_by_email_or_username_and_lockout(
    client: TestClient, repos: tuple[FakeAuthRepository, FakeChatRepository]
) -> None:
    auth_repo, _ = repos
    _signup_sample_user(client)

    # Login via email
    ok_email = client.post(
        "/api/v1/auth/login",
        json={"identifier": "RANEESHA@biolens.lk", "password": "BioLens2027"},
    )
    assert ok_email.status_code == 200
    assert "password_hash" not in ok_email.json()["user"]

    # Login via legacy `email` field with username value
    ok_user = client.post(
        "/api/v1/auth/login",
        json={"email": "raneesha_f", "password": "BioLens2027"},
    )
    assert ok_user.status_code == 200

    # Three failed logins trigger lockout (TEST_SETTINGS.max_failed_login_attempts == 3)
    for attempt in range(2):
        bad = client.post(
            "/api/v1/auth/login",
            json={"identifier": "raneesha_f", "password": "WrongPassword1"},
        )
        assert bad.status_code == 401, f"Attempt {attempt + 1} should return 401"

    locked = client.post(
        "/api/v1/auth/login",
        json={"identifier": "raneesha_f", "password": "WrongPassword1"},
    )
    assert locked.status_code == 403
    assert locked.json()["error"] == "account_locked"

    # Even correct password is rejected while locked
    still_locked = client.post(
        "/api/v1/auth/login",
        json={"identifier": "raneesha_f", "password": "BioLens2027"},
    )
    assert still_locked.status_code == 403

    # Verify DB field persisted
    stored = next(iter(auth_repo.users.values()))
    assert stored["is_locked"] is True


def test_auth_me_requires_valid_active_token(
    client: TestClient, repos: tuple[FakeAuthRepository, FakeChatRepository]
) -> None:
    auth_repo, _ = repos
    assert client.get("/api/v1/auth/me").status_code == 401

    expired = jwt.encode(
        {
            "sub": "missing",
            "exp": datetime.now(timezone.utc) - timedelta(minutes=5),
        },
        TEST_SETTINGS.jwt_secret,
        algorithm="HS256",
    )
    assert (
        client.get("/api/v1/auth/me", headers={"Authorization": f"Bearer {expired}"}).status_code
        == 401
    )

    signup = _signup_sample_user(client)
    headers = {"Authorization": f"Bearer {signup['access_token']}"}
    me = client.get("/api/v1/auth/me", headers=headers)
    assert me.status_code == 200
    assert me.json()["user"]["username"] == "raneesha_f"
    assert me.json()["profile"]["_id"] == signup["profile"]["_id"]

    # Disabled user is blocked immediately with 403
    auth_repo.users[signup["user"]["_id"]]["status"] = UserStatus.DISABLED.value
    disabled_me = client.get("/api/v1/auth/me", headers=headers)
    assert disabled_me.status_code == 403


# --- AI Health Chat Endpoints ---
def test_chat_message_grounds_reports_saves_session_and_flags_safety(
    client: TestClient, repos: tuple[FakeAuthRepository, FakeChatRepository]
) -> None:
    _, chat_repo = repos
    assert client.post("/api/v1/chat/message", json={"message": "Hello"}).status_code == 401

    signup = _signup_sample_user(client)
    headers = {"Authorization": f"Bearer {signup['access_token']}"}
    profile_id = signup["profile"]["_id"]

    chat_repo.reports["rep_oct"] = {
        "_id": "rep_oct",
        "profile_id": profile_id,
        "title": "Metabolic Panel",
        "test_date": "2026-10-14",
        "deleted_at": None,
        "patient_context": {"sex": "Female", "age_bracket": "20-29"},
        "biomarkers": [
            {
                "name": "Fasting Glucose",
                "value_raw": "115",
                "value_numeric": 115,
                "unit": "mg/dL",
                "reference_range": "70 - 99",
                "status": "high",
            }
        ],
    }

    first = client.post(
        "/api/v1/chat/message",
        headers=headers,
        json={"message": "Why is my fasting glucose high?"},
    )
    assert first.status_code == 200, first.text
    payload = first.json()
    session_id = payload["session_id"]
    assert payload["linked_report_ids"] == ["rep_oct"]
    assert payload["safety_flagged"] is False
    assert payload["reply"]["has_disclaimer"] is True
    assert payload["reply"]["disclaimer"] == MEDICAL_DISCLAIMER
    assert any("115" in b for b in payload["reply"]["comparison_bullets"])
    assert payload["message_count"] == 2

    # Append follow-up turn with emergency keyword
    follow_up = client.post(
        f"/api/v1/chat/sessions/{session_id}/messages",
        headers=headers,
        json={"message": "I am also having chest pain right now"},
    )
    assert follow_up.status_code == 200
    f_data = follow_up.json()
    assert f_data["safety_flagged"] is True
    assert "1990" in f_data["reply"]["content"]
    assert f_data["message_count"] == 4

    # Listing & retrieving session works
    sessions = client.get("/api/v1/chat/sessions", headers=headers)
    assert sessions.status_code == 200
    assert len(sessions.json()) == 1
    assert sessions.json()[0]["session_id"] == session_id

    detail = client.get(f"/api/v1/chat/sessions/{session_id}", headers=headers)
    assert detail.status_code == 200
    assert len(detail.json()["messages"]) == 4


def test_chat_blocks_cross_user_profile_and_session_access(client: TestClient) -> None:
    alice = _signup_sample_user(
        client, full_name="Alice Perera", username="alice_p", email="alice@biolens.lk"
    )
    bob = _signup_sample_user(
        client, full_name="Bob Silva", username="bob_s", email="bob@biolens.lk"
    )
    alice_headers = {"Authorization": f"Bearer {alice['access_token']}"}
    bob_headers = {"Authorization": f"Bearer {bob['access_token']}"}

    created = client.post(
        "/api/v1/chat/message",
        headers=alice_headers,
        json={"message": "Explain cholesterol levels"},
    )
    assert created.status_code == 200
    alice_session_id = created.json()["session_id"]

    # Bob cannot read Alice's chat session
    assert (
        client.get(f"/api/v1/chat/sessions/{alice_session_id}", headers=bob_headers).status_code
        == 403
    )
    # Bob cannot post to Alice's profile
    assert (
        client.post(
            "/api/v1/chat/message",
            headers=bob_headers,
            json={"message": "Snooping", "profile_id": alice["profile"]["_id"]},
        ).status_code
        == 403
    )


def test_chat_calls_groq_provider_with_mock_transport(
    repos: tuple[FakeAuthRepository, FakeChatRepository]
) -> None:
    auth_repo, chat_repo = repos
    user = {
        "_id": "user_groq",
        "username": "groq_user",
        "role": UserRole.PATIENT.value,
        "status": UserStatus.ACTIVE.value,
        "self_profile_id": "prof_groq",
        "is_locked": False,
    }
    auth_repo.users["user_groq"] = user
    auth_repo.profiles["prof_groq"] = {"_id": "prof_groq", "user_id": "user_groq"}

    groq_settings = Settings(
        dev_mode=True,
        jwt_secret="unit-test-auth-chat-secret-key-32-chars",
        ai_provider="groq",
        ai_api_key="test-key-never-real",
        ai_model="llama-3.3-70b-versatile",
    )

    def handler(request: httpx.Request) -> httpx.Response:
        assert request.url.host == "api.groq.com"
        assert request.headers["authorization"] == "Bearer test-key-never-real"
        return httpx.Response(
            200,
            json={
                "choices": [
                    {
                        "message": {
                            "content": (
                                '{"content":"Your glucose looks mildly elevated.",'
                                '"comparison_bullets":["Glucose: 115 mg/dL"],'
                                '"meal_tip":"Try red nadu rice."}'
                            )
                        }
                    }
                ]
            },
        )

    transport = httpx.MockTransport(handler)
    async_client = httpx.AsyncClient(transport=transport)
    service = ChatService(repo=chat_repo, settings=groq_settings, http_client=async_client)

    app.dependency_overrides[get_auth_repository] = lambda: auth_repo
    app.dependency_overrides[get_chat_repository] = lambda: chat_repo
    app.dependency_overrides[get_settings] = lambda: groq_settings
    app.dependency_overrides[get_chat_service] = lambda: service
    try:
        token = create_access_token(user, settings=groq_settings)
        with TestClient(app) as test_client:
            resp = test_client.post(
                "/api/v1/chat/message",
                headers={"Authorization": f"Bearer {token}"},
                json={"message": "What does my glucose mean?"},
            )
            assert resp.status_code == 200, resp.text
            data = resp.json()
            assert data["reply"]["provider"] == "groq"
            assert data["reply"]["content"] == "Your glucose looks mildly elevated."
            assert data["reply"]["meal_tip"] == "Try red nadu rice."
            assert data["reply"]["has_disclaimer"] is True
    finally:
        app.dependency_overrides.clear()
