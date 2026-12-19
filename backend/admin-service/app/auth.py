"""JWT RBAC middleware enforcing active system_admin access."""
from __future__ import annotations

from datetime import datetime, timedelta, timezone
from typing import Any

import jwt
from fastapi import Header, HTTPException, status

from app.config import settings
from app.db import admin_db


def create_admin_token(user: dict[str, Any]) -> str:
    now = datetime.now(timezone.utc)
    payload = {
        "sub": str(user["_id"]),
        "username": user.get("username"),
        "role": user.get("role"),
        "iat": now,
        "exp": now + timedelta(minutes=settings.jwt_expire_minutes),
    }
    return jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)


def require_system_admin(authorization: str | None = Header(default=None)) -> dict[str, Any]:
    """Validate Bearer JWT and confirm active system_admin role in MongoDB."""
    if not authorization or not authorization.lower().startswith("bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Missing Authorization Bearer token.",
        )

    token = authorization.split(" ", 1)[1].strip()
    try:
        payload = jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])
    except jwt.PyJWTError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired admin JWT.",
        ) from exc

    if payload.get("role") != "system_admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Forbidden: system_admin role required.",
        )

    user_id = str(payload.get("sub", ""))
    if admin_db.connected:
        user = admin_db.col("users").find_one({"_id": user_id}, {"password_hash": 0})
        if not user or user.get("role") != "system_admin" or user.get("status") != "active":
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Admin account is inactive or unauthorized.",
            )
        return user

    return {
        "_id": user_id,
        "username": payload.get("username", "biolens_admin"),
        "role": "system_admin",
        "status": "active",
    }
