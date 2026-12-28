"""Doctor Share QR & unbiased portal router skeleton (Owner: DOC / Sandun — 244170P).

Planned endpoints:
- POST   /api/v1/doctor-share/grants            -> create temporary QR pass (hashed token + OTP)
- GET    /api/v1/doctor-share/grants            -> list active/revoked passes for a profile
- DELETE /api/v1/doctor-share/grants/{grant_id} -> immediately revoke a pass
- POST   /api/v1/doctor-share/public/view       -> unbiased doctor view (hides AI analysis & PII)
"""
from __future__ import annotations

from fastapi import APIRouter

router = APIRouter(prefix="/api/v1/doctor-share", tags=["doctor_share"])


@router.get("/status")
def doctor_share_module_status() -> dict[str, str]:
    """Readiness probe confirming the doctor_share router is mounted."""
    return {"module": "doctor_share", "status": "skeleton_ready"}
