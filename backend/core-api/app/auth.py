"""Fail-closed JWT RBAC middleware enforcing active system_admin access."""

from __future__ import annotations

from datetime import datetime, timedelta, timezone
from typing import Any

import jwt
from fastapi import Depends, Header, HTTPException, status

from app.config import Settings, get_settings
from app.constants import UserRole, UserStatus
from app.db import AdminRepository, get_admin_repository


def create_admin_token(user: dict[str, Any], settings: Settings | None = None) -> str:
    """Create a signed, expiring JWT for an authenticated system_admin user."""
    cfg = settings or get_settings()
    now = datetime.now(timezone.utc)
    payload = {
        "sub": str(user["_id"]),
        "username": user.get("username"),
        "role": user.get("role"),
        "iat": now,
        "exp": now + timedelta(minutes=cfg.jwt_expire_minutes),
    }
    return jwt.encode(payload, cfg.resolved_jwt_secret(), algorithm=cfg.jwt_algorithm)


def require_system_admin(
    authorization: str | None = Header(default=None),
    repo: AdminRepository = Depends(get_admin_repository),
    settings: Settings = Depends(get_settings),
) -> dict[str, Any]:
    """Validate Bearer JWT (requiring exp/sub/role) and verify active system_admin in DB."""
    if not authorization or not authorization.lower().startswith("bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Missing Authorization Bearer token.",
        )

    token = authorization.split(" ", 1)[1].strip()
    try:
        payload = jwt.decode(
            token,
            settings.resolved_jwt_secret(),
            algorithms=[settings.jwt_algorithm],
            options={"require": ["exp", "sub", "role"]},
        )
    except jwt.PyJWTError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired admin JWT.",
        ) from exc

    if payload.get("role") != UserRole.SYSTEM_ADMIN.value:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Forbidden: system_admin role required.",
        )

    user_id = str(payload.get("sub", ""))
    user = repo.find_user_by_id(user_id)
    if (
        not user
        or user.get("role") != UserRole.SYSTEM_ADMIN.value
        or user.get("status") != UserStatus.ACTIVE.value
    ):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin account is inactive or unauthorized.",
        )
    return user
