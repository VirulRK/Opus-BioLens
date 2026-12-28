"""Health Goals router skeleton (Co-owners: AI / Raneesha & TL / Virul).

Planned endpoints:
- GET    /api/v1/goals             -> list health goals for an authorized profile
- POST   /api/v1/goals             -> create a biomarker target goal
- PATCH  /api/v1/goals/{goal_id}   -> update target value, date, or status
- DELETE /api/v1/goals/{goal_id}   -> delete a goal
"""
from __future__ import annotations

from fastapi import APIRouter

router = APIRouter(prefix="/api/v1/goals", tags=["health_goals"])


@router.get("/status")
def goals_module_status() -> dict[str, str]:
    """Readiness probe confirming the health_goals router is mounted."""
    return {"module": "health_goals", "status": "skeleton_ready"}
