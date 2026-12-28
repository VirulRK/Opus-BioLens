"""Biomarker Trends & Catalog router skeleton (Owner: REP / Vidath — 244002F).

Planned endpoints:
- GET /api/v1/trends/{profile_id}/{canonical_key} -> cross-lab time-series biomarker points
- GET /api/v1/trends/catalog                      -> read-only clinical biomarker catalog lookup
"""
from __future__ import annotations

from fastapi import APIRouter

router = APIRouter(prefix="/api/v1/trends", tags=["trends"])


@router.get("/status")
def trends_module_status() -> dict[str, str]:
    """Readiness probe confirming the trends router is mounted."""
    return {"module": "trends", "status": "skeleton_ready"}
