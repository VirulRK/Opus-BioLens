"""Auth router skeleton (Owner: AI / Raneesha — 244061H).

Planned endpoints:
- POST /api/v1/auth/signup  -> register user (bcrypt hash + auto-create self profile + JWT)
- POST /api/v1/auth/login   -> verify credentials + lockout checks + issue JWT
- GET  /api/v1/auth/me      -> return current authenticated user profile
"""
from __future__ import annotations

from fastapi import APIRouter

router = APIRouter(prefix="/api/v1/auth", tags=["auth"])


@router.get("/status")
def auth_module_status() -> dict[str, str]:
    """Readiness probe confirming the auth router is mounted."""
    return {"module": "auth", "status": "skeleton_ready"}
