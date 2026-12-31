"""Authentication and Rule 1 RBAC authorization helpers."""
from __future__ import annotations

from typing import Any

import jwt
from fastapi import Header

from app.config import settings
from app.constants import (
    AUTH_BEARER_PREFIX,
    COL_PROFILE_ACCESS,
    COL_PROFILES,
    DOCTOR_PORTAL_SCOPE,
    HEADER_PROFILE_ID,
    AccessRole,
    ErrorCode,
)
from app.db import DatabaseManager
from app.errors import ServiceError


def _extract_bearer_token(authorization: str | None) -> str | None:
    if not authorization:
        return None
    if not authorization.lower().startswith(AUTH_BEARER_PREFIX):
        raise ServiceError(ErrorCode.UNAUTHORIZED, "Invalid Authorization header format.", 401)
    token = authorization[len(AUTH_BEARER_PREFIX) :].strip()
    if not token:
        raise ServiceError(ErrorCode.UNAUTHORIZED, "Authorization Bearer token is empty.", 401)
    return token


def get_current_user_id(authorization: str | None = Header(default=None)) -> str:
    """Resolve authenticated patient user_id from Bearer JWT (DEV_MODE fallback when omitted)."""
    token = _extract_bearer_token(authorization)
    if token is None:
        if settings.dev_mode:
            return settings.dev_user_id
        raise ServiceError(ErrorCode.UNAUTHORIZED, "Missing Authorization Bearer token.", 401)

    try:
        payload = jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])
    except jwt.PyJWTError as exc:
        raise ServiceError(ErrorCode.INVALID_TOKEN, "Authentication token is invalid or expired.", 401) from exc

    user_id = payload.get("sub") or payload.get("user_id")
    if not user_id:
        raise ServiceError(ErrorCode.INVALID_TOKEN, "Authentication token missing user identifier.", 401)
    return str(user_id)


def get_header_profile_id(
    x_biolens_profile_id: str | None = Header(default=None, alias=HEADER_PROFILE_ID),
) -> str | None:
    """Read optional X-BioLens-Profile-Id header."""
    if not x_biolens_profile_id:
        return None
    cleaned = x_biolens_profile_id.strip()
    return cleaned or None


def resolve_profile_id(query_profile_id: str | None, header_profile_id: str | None) -> str:
    """Resolve target profile_id from query param, header, or DEV_MODE default."""
    candidate = (query_profile_id or "").strip() or (header_profile_id or "").strip()
    if candidate:
        return candidate
    if settings.dev_mode:
        return settings.dev_profile_id
    raise ServiceError(ErrorCode.VALIDATION_ERROR, "profile_id is required.", 422)


def authorize_profile_access(
    db: DatabaseManager,
    user_id: str,
    profile_id: str,
    require_privileged: bool = True,
) -> dict[str, Any]:
    """Enforce Rule 1 RBAC: owner or active privileged delegate (blocks view_only with 403)."""
    profile = db.col(COL_PROFILES).find_one({"_id": profile_id})
    if not profile:
        raise ServiceError(ErrorCode.PROFILE_NOT_FOUND, "Profile not found.", 404)

    owner_id = profile.get("user_id") or profile.get("owner_user_id")
    if owner_id == user_id:
        return profile

    access = db.col(COL_PROFILE_ACCESS).find_one(
        {
            "profile_id": profile_id,
            "grantee_user_id": user_id,
            "status": "active",
        }
    )
    if not access:
        raise ServiceError(ErrorCode.FORBIDDEN, "You do not have access to this profile.", 403)

    if require_privileged and access.get("role") != AccessRole.PRIVILEGED.value:
        raise ServiceError(
            ErrorCode.FORBIDDEN,
            "Privileged profile access is required to manage Doctor Share passes.",
            403,
        )

    return profile


def decode_portal_session_token(token: str, expected_grant_id: str | None = None) -> dict[str, Any]:
    """Verify a signed doctor portal device session JWT and optionally match grant_id."""
    try:
        claims = jwt.decode(
            token,
            settings.portal_session_secret,
            algorithms=[settings.jwt_algorithm],
            options={"verify_exp": False},
        )
    except jwt.PyJWTError as exc:
        raise ServiceError(ErrorCode.INVALID_SESSION, "Invalid doctor portal session token.", 401) from exc

    if claims.get("scope") != DOCTOR_PORTAL_SCOPE or not claims.get("grant_id"):
        raise ServiceError(ErrorCode.INVALID_SESSION, "Invalid doctor portal session scope.", 401)

    if expected_grant_id and claims["grant_id"] != expected_grant_id:
        raise ServiceError(ErrorCode.INVALID_SESSION, "Session token does not match requested grant.", 403)

    return claims


def require_portal_session(grant_id: str, authorization: str | None) -> dict[str, Any]:
    """Extract and validate Authorization Bearer device_session_token for a grant route."""
    token = _extract_bearer_token(authorization)
    if not token:
        raise ServiceError(ErrorCode.UNAUTHORIZED, "Missing doctor portal session token.", 401)
    return decode_portal_session_token(token, expected_grant_id=grant_id)
