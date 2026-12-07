"""JWT Bearer authentication with optional DEV_MODE bypass for local testing."""
from __future__ import annotations

from fastapi import Header

from app.config import settings
from app.errors import ReportError

try:
    import jwt

    JWT_AVAILABLE = True
except ImportError:
    JWT_AVAILABLE = False


def get_current_user_id(authorization: str | None = Header(default=None)) -> str:
    """Extract authenticated user_id from Bearer JWT (or allow local dev user when DEV_MODE=true)."""
    if not authorization:
        if settings.dev_mode:
            return "dev-local-user"
        raise ReportError("unauthorized", "Missing Authorization Bearer token.", 401)

    parts = authorization.split()
    if len(parts) != 2 or parts[0].lower() != "bearer":
        raise ReportError("unauthorized", "Invalid Authorization header format.", 401)

    token = parts[1]
    if not JWT_AVAILABLE:
        if settings.dev_mode:
            return "dev-local-user"
        raise ReportError("auth_unavailable", "PyJWT is not installed on the server.", 503)

    try:
        payload = jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])
    except Exception as exc:
        raise ReportError("invalid_token", "Authentication token is invalid or expired.", 401) from exc

    user_id = payload.get("sub") or payload.get("user_id")
    if not user_id:
        raise ReportError("invalid_token", "Token missing user identifier.", 401)
    return str(user_id)
