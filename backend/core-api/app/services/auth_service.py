"""Business logic service for BioLens user registration, login, and profile hydration."""

from __future__ import annotations

import logging
from typing import Any
from uuid import uuid4

from fastapi import Depends
from pymongo.errors import DuplicateKeyError

from app.config import Settings, get_settings
from app.constants import MIN_DEV_PASSWORD_LENGTH, UserRole, UserStatus
from app.db import utc_now
from app.errors import AdminServiceError
from app.repositories.auth_repository import AuthRepository, get_auth_repository
from app.schemas_auth_chat import AuthMeResponse, AuthTokenResponse, LoginRequest, SignupRequest
from app.security import create_access_token, hash_password, verify_password

logger = logging.getLogger(__name__)


class AuthService:
    """Encapsulates sign-up, password hashing, lockout checks, and JWT issuance."""

    def __init__(self, repo: AuthRepository, settings: Settings) -> None:
        self._repo = repo
        self._settings = settings

    @staticmethod
    def _default_dashboard_preferences() -> dict[str, Any]:
        return {
            "pinned_biomarkers": [],
            "selected_pinned_biomarker": None,
            "trajectory_biomarkers": [],
            "trajectory_report_filters": {},
        }

    def signup(self, body: SignupRequest) -> AuthTokenResponse:
        """Register a new patient account, auto-create a self profile, and issue a JWT."""
        if self._repo.find_user_by_email(body.email):
            raise AdminServiceError(
                code="email_already_exists",
                message="An account with this email address already exists.",
                status_code=409,
            )
        if self._repo.find_user_by_username(body.username):
            raise AdminServiceError(
                code="username_already_exists",
                message="This username is already taken.",
                status_code=409,
            )

        now = utc_now()
        user_id = f"user_{uuid4().hex[:12]}"
        profile_id = f"prof_{uuid4().hex[:12]}"

        user_doc: dict[str, Any] = {
            "_id": user_id,
            "username": body.username,
            "full_name": body.full_name,
            "email": body.email,
            "password_hash": hash_password(body.password),
            "role": UserRole.PATIENT.value,
            "status": UserStatus.ACTIVE.value,
            "self_profile_id": profile_id,
            "lab_id": None,
            "is_locked": False,
            "failed_login_attempts": 0,
            "last_login_at": now,
            "created_at": now,
            "updated_at": now,
        }
        profile_doc: dict[str, Any] = {
            "_id": profile_id,
            "user_id": user_id,
            "full_name": body.full_name,
            "is_dependent": False,
            "age": body.age,
            "sex": body.sex,
            "weight_kg": body.weight_kg,
            "blood_type": body.blood_type,
            "dashboard_preferences": self._default_dashboard_preferences(),
            "created_at": now,
            "updated_at": now,
        }

        try:
            safe_user = self._repo.insert_user(user_doc)
        except DuplicateKeyError as exc:
            raise AdminServiceError(
                code="account_already_exists",
                message="An account with this email or username already exists.",
                status_code=409,
            ) from exc

        try:
            profile = self._repo.insert_profile(profile_doc)
        except Exception:
            logger.exception("Self-profile creation failed for %s; rolling back user.", user_id)
            self._repo.delete_user(user_id)
            raise

        token = create_access_token(safe_user, self._settings)
        logger.info("Registered new patient account %s (profile=%s)", user_id, profile_id)
        return AuthTokenResponse(
            access_token=token,
            expires_in_minutes=self._settings.jwt_expire_minutes,
            user=safe_user,
            profile=profile,
        )

    def login(self, body: LoginRequest) -> AuthTokenResponse:
        """Verify credentials with lockout protection and issue a signed Bearer JWT."""
        user = self._repo.find_user_for_login(body.identifier)
        if not user:
            raise AdminServiceError(
                code="invalid_credentials",
                message="Invalid email/username or password.",
                status_code=401,
            )

        if user.get("status") != UserStatus.ACTIVE.value:
            raise AdminServiceError(
                code="account_disabled",
                message="This account has been disabled. Please contact support.",
                status_code=403,
            )

        if user.get("is_locked"):
            raise AdminServiceError(
                code="account_locked",
                message="This account is temporarily locked due to repeated failed sign-ins.",
                status_code=403,
            )

        pw_hash = str(user.get("password_hash", ""))
        valid = False
        if pw_hash.startswith("$2"):
            valid = verify_password(body.password, pw_hash)
        elif self._settings.dev_mode and pw_hash == "DEV_SEEDED_ACCOUNT":
            valid = len(body.password) >= MIN_DEV_PASSWORD_LENGTH

        user_id = str(user["_id"])
        now = utc_now()
        if not valid:
            attempts = int(user.get("failed_login_attempts", 0)) + 1
            should_lock = attempts >= self._settings.max_failed_login_attempts
            self._repo.update_user_fields(
                user_id,
                {
                    "failed_login_attempts": attempts,
                    "is_locked": should_lock,
                    "updated_at": now,
                },
            )
            if should_lock:
                raise AdminServiceError(
                    code="account_locked",
                    message=(
                        "Account locked after too many failed login attempts. "
                        "Please contact an administrator to unlock it."
                    ),
                    status_code=403,
                )
            raise AdminServiceError(
                code="invalid_credentials",
                message="Invalid email/username or password.",
                status_code=401,
            )

        safe_user = self._repo.update_user_fields(
            user_id,
            {
                "failed_login_attempts": 0,
                "is_locked": False,
                "last_login_at": now,
                "updated_at": now,
            },
        )
        if not safe_user:
            raise AdminServiceError(
                code="account_not_found",
                message="Unable to load authenticated user account.",
                status_code=404,
            )

        profile = (
            self._repo.find_profile_by_id(str(safe_user["self_profile_id"]))
            if safe_user.get("self_profile_id")
            else None
        )
        token = create_access_token(safe_user, self._settings)
        logger.info("User %s signed in successfully.", user_id)
        return AuthTokenResponse(
            access_token=token,
            expires_in_minutes=self._settings.jwt_expire_minutes,
            user=safe_user,
            profile=profile,
        )

    def get_me(self, current_user: dict[str, Any]) -> AuthMeResponse:
        """Return the authenticated user's safe record and linked self health profile."""
        self_profile_id = current_user.get("self_profile_id")
        profile = (
            self._repo.find_profile_by_id(str(self_profile_id)) if self_profile_id else None
        )
        return AuthMeResponse(user=current_user, profile=profile)


def get_auth_service(
    repo: AuthRepository = Depends(get_auth_repository),
    settings: Settings = Depends(get_settings),
) -> AuthService:
    """FastAPI dependency provider for AuthService."""
    return AuthService(repo=repo, settings=settings)
