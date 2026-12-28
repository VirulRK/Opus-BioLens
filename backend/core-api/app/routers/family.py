"""Family & profile switching router skeleton (Owner: FAM / Anuththara — 244157H).

Planned endpoints:
- GET  /api/v1/family/profiles                 -> list accessible profiles for switching
- POST /api/v1/family/profiles/dependent       -> create child/elderly dependent profile
- GET  /api/v1/family/users/search             -> username prefix search (name + username only)
- POST /api/v1/family/invites                  -> send caregiver invite / access request
- POST /api/v1/family/invites/{id}/respond     -> accept or decline invite (transaction)
"""
from __future__ import annotations

from fastapi import APIRouter

router = APIRouter(prefix="/api/v1/family", tags=["family"])


@router.get("/status")
def family_module_status() -> dict[str, str]:
    """Readiness probe confirming the family router is mounted."""
    return {"module": "family", "status": "skeleton_ready"}
