"""JWT Bearer authentication with strict exp verification and optional DEV_MODE bypass."""
from __future__ import annotations

import logging

from fastapi import Header

from app.config import INSECURE_DEFAULT_JWT_SECRET, settings
from app.errors import ReportError

logger = logging.getLogger(__name__)

try:
    import jwt

    JWT_AVAILABLE = True
except ImportError:
    JWT_AVAILABLE = False


def get_current_user_id(authorization: str | None = Header(default=None)) -> str:
    """Extract authenticated user_id from Bearer JWT (with strict `exp` enforcement).

    When `DEV_MODE=true` and no Authorization header is sent, falls back to
    `dev-local-user` so local Swagger/UI testing works without a login server.
    """
    if not authorization:
        if settings.dev_mode:
            return "dev-local-user"
        logger.warning("Rejected unauthenticated request: missing Authorization header.")
        raise ReportError("unauthorized", "Missing Authorization Bearer token.", 401)

    parts = authorization.split()
    if len(parts) != 2 or parts[0].lower() != "bearer":
        logger.warning("Rejected request with malformed Authorization header.")
        raise ReportError("unauthorized", "Invalid Authorization header format.", 401)

    token = parts[1]
    if not JWT_AVAILABLE:
        if settings.dev_mode:
            return "dev-local-user"
        logger.error("PyJWT is not installed in production mode.")
        raise ReportError("auth_unavailable", "PyJWT is not installed on the server.", 503)

    secret = settings.jwt_secret
    if not settings.dev_mode and (not secret or secret == INSECURE_DEFAULT_JWT_SECRET):
        logger.error("JWT_SECRET is missing or insecure while DEV_MODE=false.")
        raise ReportError(
            "auth_misconfigured",
            "Server authentication secret is not securely configured.",
            503,
        )
    if not secret:
        secret = INSECURE_DEFAULT_JWT_SECRET

    try:
        payload = jwt.decode(
            token,
            secret,
            algorithms=[settings.jwt_algorithm],
            options={"require": ["exp"]},
        )
    except Exception as exc:
        logger.warning("JWT verification failed: %s", type(exc).__name__)
        raise ReportError("invalid_token", "Authentication token is invalid or expired.", 401) from exc

    user_id = payload.get("sub") or payload.get("user_id")
    if not user_id:
        logger.warning("JWT decoded but missing sub/user_id claim.")
        raise ReportError("invalid_token", "Token missing user identifier.", 401)
    return str(user_id)
