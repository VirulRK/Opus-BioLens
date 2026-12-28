"""AI Health Chat router skeleton (Owner: AI / Raneesha — 244061H).

Planned endpoints:
- GET  /api/v1/chat/sessions                -> list user chat sessions
- POST /api/v1/chat/sessions/{id}/messages  -> send PII-free lab-grounded prompt & persist turn
"""
from __future__ import annotations

from fastapi import APIRouter

router = APIRouter(prefix="/api/v1/chat", tags=["ai_chat"])


@router.get("/status")
def chat_module_status() -> dict[str, str]:
    """Readiness probe confirming the ai_chat router is mounted."""
    return {"module": "ai_chat", "status": "skeleton_ready"}
