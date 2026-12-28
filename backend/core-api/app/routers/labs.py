"""Lab Admin Portal & Report Delivery router skeleton (Owner: REP / Vidath — 244002F).

Planned endpoints:
- POST /api/v1/labs/deliveries         -> ingest & deliver a verified lab PDF directly to a patient
- GET  /api/v1/labs/deliveries         -> list deliveries pushed by the authenticated partner lab
- GET  /api/v1/labs/me                 -> view/update partner lab branch metadata
"""
from __future__ import annotations

from fastapi import APIRouter

router = APIRouter(prefix="/api/v1/labs", tags=["lab_portal"])


@router.get("/status")
def labs_module_status() -> dict[str, str]:
    """Readiness probe confirming the lab_portal router is mounted."""
    return {"module": "lab_portal", "status": "skeleton_ready"}
