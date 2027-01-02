"""Thin HTTP router for BioLens Auth (Owner: AI / Raneesha — 244061H).

Endpoints:
- GET  /api/v1/auth/status  -> readiness probe
- POST /api/v1/auth/signup  -> register user (bcrypt hash + self profile + JWT)
- POST /api/v1/auth/login   -> verify credentials + lockout checks + issue JWT
- GET  /api/v1/auth/me      -> return authenticated user & self profile
"""

from __future__ import annotations

from typing import Any

from fastapi import APIRouter, Depends, status

from app.schemas_auth_chat import AuthMeResponse, AuthTokenResponse, LoginRequest, SignupRequest
from app.security import require_current_user
from app.services.auth_service import AuthService, get_auth_service

router = APIRouter(prefix="/api/v1/auth", tags=["auth"])


@router.get("/status")
def auth_module_status() -> dict[str, str]:
    """Readiness probe confirming the auth router is mounted and operational."""
    return {"module": "auth", "status": "ready"}


@router.post("/signup", response_model=AuthTokenResponse, status_code=status.HTTP_201_CREATED)
def signup(
    body: SignupRequest,
    service: AuthService = Depends(get_auth_service),
) -> AuthTokenResponse:
    """Create a new patient account, auto-create a self profile, and return a Bearer JWT."""
    return service.signup(body)


@router.post("/login", response_model=AuthTokenResponse)
def login(
    body: LoginRequest,
    service: AuthService = Depends(get_auth_service),
) -> AuthTokenResponse:
    """Authenticate an active user by email or username and return a Bearer JWT."""
    return service.login(body)


@router.get("/me", response_model=AuthMeResponse)
def get_me(
    current_user: dict[str, Any] = Depends(require_current_user),
    service: AuthService = Depends(get_auth_service),
) -> AuthMeResponse:
    """Return the currently authenticated user account and linked self profile."""
    return service.get_me(current_user)
