"""Thin HTTP router for BioLens AI Health Chat (Owner: AI / Raneesha — 244061H).

Endpoints:
- GET  /api/v1/chat/status                  -> readiness probe
- POST /api/v1/chat/message                 -> send PII-free lab prompt & persist turn
- GET  /api/v1/chat/sessions                -> list user chat sessions
- GET  /api/v1/chat/sessions/{session_id}   -> retrieve a single chat session
- POST /api/v1/chat/sessions/{session_id}/messages -> append turn to an existing session
"""

from __future__ import annotations

from typing import Any

from fastapi import APIRouter, Depends, Query

from app.schemas_auth_chat import (
    ChatMessageRequest,
    ChatMessageResponse,
    ChatSessionSummary,
)
from app.security import require_current_user
from app.services.chat_service import ChatService, get_chat_service

router = APIRouter(prefix="/api/v1/chat", tags=["ai_chat"])


@router.get("/status")
def chat_module_status() -> dict[str, str]:
    """Readiness probe confirming the ai_chat router is mounted and operational."""
    return {"module": "ai_chat", "status": "ready"}


@router.post("/message", response_model=ChatMessageResponse)
async def send_chat_message(
    body: ChatMessageRequest,
    current_user: dict[str, Any] = Depends(require_current_user),
    service: ChatService = Depends(get_chat_service),
) -> ChatMessageResponse:
    """Send a question to AI Health Chat and persist the turn in chat_sessions."""
    return await service.send_message(body, current_user)


@router.get("/sessions", response_model=list[ChatSessionSummary])
def list_chat_sessions(
    profile_id: str | None = Query(default=None),
    current_user: dict[str, Any] = Depends(require_current_user),
    service: ChatService = Depends(get_chat_service),
) -> list[ChatSessionSummary]:
    """List AI Health Chat sessions for the authenticated user's profile."""
    return service.list_sessions(current_user, profile_id=profile_id)


@router.get("/sessions/{session_id}")
def get_chat_session(
    session_id: str,
    current_user: dict[str, Any] = Depends(require_current_user),
    service: ChatService = Depends(get_chat_service),
) -> dict[str, Any]:
    """Retrieve a single chat session after verifying profile access."""
    return service.get_session(session_id, current_user)


@router.post("/sessions/{session_id}/messages", response_model=ChatMessageResponse)
async def append_session_message(
    session_id: str,
    body: ChatMessageRequest,
    current_user: dict[str, Any] = Depends(require_current_user),
    service: ChatService = Depends(get_chat_service),
) -> ChatMessageResponse:
    """Append a new prompt and AI reply turn to an existing chat session."""
    return await service.send_message(body, current_user, session_id_override=session_id)
