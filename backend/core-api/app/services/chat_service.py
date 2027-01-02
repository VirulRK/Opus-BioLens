"""Business logic service for BioLens AI Health Chat.

Grounds replies with strictly PII-free biomarker summaries from MongoDB, checks
for urgent clinical safety keywords, enforces the medical disclaimer on every
assistant turn, and persists conversations in `chat_sessions`.
"""

from __future__ import annotations

import json
import logging
import re
from typing import Any
from uuid import uuid4

import httpx
from fastapi import Depends

from app.config import Settings, get_settings
from app.db import to_iso_utc, utc_now
from app.errors import AdminServiceError
from app.repositories.chat_repository import ChatRepository, get_chat_repository
from app.schemas_auth_chat import (
    ChatAssistantReply,
    ChatMessageRequest,
    ChatMessageResponse,
    ChatSessionSummary,
)

logger = logging.getLogger(__name__)

MEDICAL_DISCLAIMER = (
    "This guidance is for general educational purposes only and is not a medical diagnosis. "
    "Please discuss your results with a qualified healthcare professional."
)

EMERGENCY_GUIDANCE = (
    "If you are experiencing severe or sudden symptoms (such as chest pain, trouble breathing, "
    "stroke signs, heavy bleeding, or thoughts of self-harm), please seek immediate emergency "
    "medical care or call 1990 (Suwa Seriya) in Sri Lanka right away."
)

SAFETY_KEYWORDS: tuple[str, ...] = (
    "chest pain",
    "shortness of breath",
    "can't breathe",
    "cannot breathe",
    "difficulty breathing",
    "stroke",
    "slurred speech",
    "suicidal",
    "kill myself",
    "self-harm",
    "overdose",
    "severe bleeding",
    "unconscious",
    "fainting",
    "heart attack",
)

CHAT_SYSTEM_PROMPT = """You are BioLens AI Health Chat, a warm, patient-friendly medical
education assistant for users in Sri Lanka.
You receive ONLY strictly PII-free lab biomarker summaries (never names, NICs, DOBs,
phone numbers, or emails).
Respond with STRICT JSON matching this schema:
{
  "content": "string (clear plain-English answer grounded ONLY in provided biomarkers)",
  "comparison_bullets": ["string (concise bullet observations quoting exact values & units)"],
  "meal_tip": "string or null (practical Sri Lankan dietary/lifestyle tip when relevant)"
}
RULES:
1. Never diagnose diseases or prescribe/stop medication.
2. Only cite exact values, units, and reference ranges from context. Never invent numbers.
3. If no lab reports are provided, answer general wellness questions safely and suggest
   uploading a lab report for personalized insights.
4. Keep explanations concise, calm, and culturally appropriate for Sri Lanka (e.g., red
   nadu rice, kurakkan, dhal, gotukola mallum, 30 min brisk walking).
"""

_ALLOWED_BIOMARKER_KEYS = (
    "name",
    "raw_name",
    "canonical_key",
    "value_raw",
    "value_numeric",
    "unit",
    "reference_range",
    "ref_min",
    "ref_max",
    "status",
)


def detect_safety_flag(message: str) -> bool:
    """Return True if a user prompt mentions emergency or crisis symptoms."""
    lowered = message.lower()
    return any(keyword in lowered for keyword in SAFETY_KEYWORDS)


def sanitize_report_context(reports: list[dict[str, Any]]) -> list[dict[str, Any]]:
    """Strip any unexpected fields so strictly PII-free clinical context reaches the LLM."""
    sanitized: list[dict[str, Any]] = []
    for report in reports:
        raw_biomarkers = report.get("biomarkers") or []
        clean_markers: list[dict[str, Any]] = []
        for marker in raw_biomarkers:
            if not isinstance(marker, dict):
                continue
            clean_markers.append(
                {key: marker[key] for key in _ALLOWED_BIOMARKER_KEYS if key in marker}
            )
        ctx = report.get("patient_context") or {}
        clean_ctx = (
            {k: ctx[k] for k in ("sex", "age_bracket") if k in ctx}
            if isinstance(ctx, dict)
            else {}
        )
        analysis = report.get("analysis") or {}
        clean_summary = analysis.get("summary") if isinstance(analysis, dict) else None
        sanitized.append(
            {
                "report_id": str(report.get("_id", "")),
                "title": report.get("title") or report.get("report_type") or "Lab Report",
                "test_date": report.get("test_date"),
                "patient_context": clean_ctx,
                "biomarkers": clean_markers,
                "summary": clean_summary,
            }
        )
    return sanitized


def _parse_json_object(raw_text: str) -> dict[str, Any]:
    clean = (raw_text or "").strip()
    if clean.startswith("```"):
        clean = re.sub(r"^```(?:json)?\s*", "", clean, flags=re.IGNORECASE)
        clean = re.sub(r"\s*```$", "", clean)
    parsed = json.loads(clean)
    if not isinstance(parsed, dict):
        raise ValueError("LLM response must be a JSON object.")
    return parsed


def _build_session_title(message: str) -> str:
    compact = re.sub(r"\s+", " ", message.strip())
    return compact[:57] + "..." if len(compact) > 60 else compact


def _build_mock_reply(
    message: str,
    reports_context: list[dict[str, Any]],
    safety_flagged: bool,
) -> ChatAssistantReply:
    """Generate a grounded educational response when AI_PROVIDER=mock or key is unset."""
    bullets: list[str] = []
    for report in reports_context[:2]:
        date_label = report.get("test_date") or "recent"
        for marker in report.get("biomarkers", []):
            if marker.get("status") in {"high", "low", "abnormal"} and len(bullets) < 4:
                name = marker.get("name") or marker.get("raw_name") or marker.get("canonical_key")
                val = (
                    marker.get("value_raw")
                    if marker.get("value_raw") is not None
                    else marker.get("value_numeric")
                )
                unit = marker.get("unit") or ""
                status = marker.get("status")
                bullets.append(f"{name} ({date_label}): {val} {unit} ({status}).".strip())

    if safety_flagged:
        content = EMERGENCY_GUIDANCE
        meal_tip = None
    elif bullets:
        content = (
            f"Regarding your question about '{_build_session_title(message)}', "
            "here are the notable markers from your linked BioLens lab reports:"
        )
        meal_tip = (
            "Consider red nadu rice, kurakkan, gotukola mallum, and dhal while limiting "
            "deep-fried short eats and sugary drinks, paired with a 30-minute brisk walk."
        )
    else:
        content = (
            "I don't see any abnormal lab markers linked to this chat yet. "
            "Upload or link a lab report to get personalized educational explanations, "
            "or ask me about specific biomarkers like Fasting Glucose, HbA1c, or LDL."
        )
        meal_tip = (
            "A balanced Sri Lankan plate with vegetables, leafy greens (mallum), "
            "lentils (dhal), and moderate portions of unrefined rice supports steady energy."
        )

    return ChatAssistantReply(
        content=content,
        comparison_bullets=bullets,
        meal_tip=meal_tip,
        has_disclaimer=True,
        disclaimer=MEDICAL_DISCLAIMER,
        safety_flagged=safety_flagged,
        provider="mock",
    )


class ChatService:
    """Encapsulates AI Health Chat authorization, PII-free grounding, LLM calls & storage."""

    def __init__(
        self,
        repo: ChatRepository,
        settings: Settings,
        http_client: httpx.AsyncClient | None = None,
    ) -> None:
        self._repo = repo
        self._settings = settings
        self._http_client = http_client

    def _authorize_profile(
        self, current_user: dict[str, Any], requested_profile_id: str | None
    ) -> str:
        """Resolve and verify the user can access the target health profile."""
        user_id = str(current_user["_id"])
        profile_id = requested_profile_id or str(current_user.get("self_profile_id") or "")
        if not profile_id:
            raise AdminServiceError(
                code="profile_not_found",
                message="No health profile is linked to this account.",
                status_code=404,
            )

        profile = self._repo.find_profile_by_id(profile_id)
        if not profile:
            raise AdminServiceError(
                code="profile_not_found",
                message="Requested health profile was not found.",
                status_code=404,
            )

        if profile.get("user_id") == user_id:
            return profile_id

        if self._repo.has_active_profile_access(profile_id, user_id):
            return profile_id

        raise AdminServiceError(
            code="forbidden_profile_access",
            message="You do not have permission to access chat sessions for this profile.",
            status_code=403,
        )

    async def _call_llm(
        self,
        message: str,
        reports_context: list[dict[str, Any]],
        history: list[dict[str, Any]],
    ) -> dict[str, Any]:
        """Call the configured Frontier AI provider using strictly PII-free context."""
        provider = self._settings.ai_provider
        api_key = self._settings.ai_api_key
        recent_turns = [
            {"role": m.get("role"), "content": m.get("content", "")}
            for m in history[-6:]
            if m.get("role") in {"user", "assistant"} and m.get("content")
        ]
        user_payload = json.dumps(
            {
                "question": message,
                "linked_reports": reports_context,
                "recent_history": recent_turns,
            },
            ensure_ascii=False,
        )

        owns_client = self._http_client is None
        client = self._http_client or httpx.AsyncClient(timeout=40.0)
        try:
            if provider == "groq":
                model = self._settings.ai_model or "llama-3.3-70b-versatile"
                resp = await client.post(
                    "https://api.groq.com/openai/v1/chat/completions",
                    headers={"Authorization": f"Bearer {api_key}"},
                    json={
                        "model": model,
                        "response_format": {"type": "json_object"},
                        "temperature": 0.25,
                        "messages": [
                            {"role": "system", "content": CHAT_SYSTEM_PROMPT},
                            {"role": "user", "content": user_payload},
                        ],
                    },
                )
                resp.raise_for_status()
                return _parse_json_object(resp.json()["choices"][0]["message"]["content"])

            if provider == "gemini":
                model = self._settings.ai_model or "gemini-2.5-flash"
                url = (
                    f"https://generativelanguage.googleapis.com/v1beta/models/"
                    f"{model}:generateContent"
                )
                resp = await client.post(
                    url,
                    headers={"x-goog-api-key": api_key},
                    json={
                        "system_instruction": {"parts": [{"text": CHAT_SYSTEM_PROMPT}]},
                        "contents": [{"role": "user", "parts": [{"text": user_payload}]}],
                        "generationConfig": {
                            "responseMimeType": "application/json",
                            "temperature": 0.25,
                        },
                    },
                )
                resp.raise_for_status()
                text = resp.json()["candidates"][0]["content"]["parts"][0]["text"]
                return _parse_json_object(text)

            if provider == "openai":
                model = self._settings.ai_model or "gpt-4o-mini"
                resp = await client.post(
                    "https://api.openai.com/v1/chat/completions",
                    headers={"Authorization": f"Bearer {api_key}"},
                    json={
                        "model": model,
                        "response_format": {"type": "json_object"},
                        "temperature": 0.25,
                        "messages": [
                            {"role": "system", "content": CHAT_SYSTEM_PROMPT},
                            {"role": "user", "content": user_payload},
                        ],
                    },
                )
                resp.raise_for_status()
                return _parse_json_object(resp.json()["choices"][0]["message"]["content"])

            if provider == "azure_openai":
                if not self._settings.azure_openai_endpoint or not self._settings.ai_model:
                    raise AdminServiceError(
                        code="ai_misconfigured",
                        message="AZURE_OPENAI_ENDPOINT and AI_MODEL are required for azure_openai.",
                        status_code=500,
                    )
                url = (
                    f"{self._settings.azure_openai_endpoint.rstrip('/')}/openai/deployments/"
                    f"{self._settings.ai_model}/chat/completions"
                    f"?api-version={self._settings.azure_openai_api_version}"
                )
                resp = await client.post(
                    url,
                    headers={"api-key": api_key},
                    json={
                        "response_format": {"type": "json_object"},
                        "temperature": 0.25,
                        "messages": [
                            {"role": "system", "content": CHAT_SYSTEM_PROMPT},
                            {"role": "user", "content": user_payload},
                        ],
                    },
                )
                resp.raise_for_status()
                return _parse_json_object(resp.json()["choices"][0]["message"]["content"])

            raise AdminServiceError(
                code="unsupported_ai_provider",
                message=f"Unsupported AI_PROVIDER: {provider}",
                status_code=500,
            )
        except AdminServiceError:
            raise
        except (httpx.HTTPError, KeyError, IndexError, ValueError) as exc:
            logger.exception("AI Health Chat provider '%s' failed: %s", provider, exc)
            raise AdminServiceError(
                code="ai_provider_error",
                message="AI Health Chat is temporarily unavailable. Please try again shortly.",
                status_code=502,
            ) from exc
        finally:
            if owns_client:
                await client.aclose()

    async def _generate_reply(
        self,
        message: str,
        reports_context: list[dict[str, Any]],
        history: list[dict[str, Any]],
        safety_flagged: bool,
    ) -> ChatAssistantReply:
        if self._settings.ai_provider == "mock" or not self._settings.ai_api_key:
            return _build_mock_reply(message, reports_context, safety_flagged)

        raw = await self._call_llm(message, reports_context, history)
        content = str(raw.get("content") or "").strip()
        if not content:
            raise AdminServiceError(
                code="ai_empty_response",
                message="AI provider returned an empty response.",
                status_code=502,
            )
        if safety_flagged:
            content = f"{EMERGENCY_GUIDANCE}\n\n{content}"

        raw_bullets = raw.get("comparison_bullets")
        bullets = (
            [str(b).strip() for b in raw_bullets if b is not None and str(b).strip()]
            if isinstance(raw_bullets, list)
            else []
        )
        raw_tip = raw.get("meal_tip")
        meal_tip = str(raw_tip).strip() if raw_tip is not None and str(raw_tip).strip() else None

        return ChatAssistantReply(
            content=content,
            comparison_bullets=bullets,
            meal_tip=meal_tip,
            has_disclaimer=True,
            disclaimer=MEDICAL_DISCLAIMER,
            safety_flagged=safety_flagged,
            provider=self._settings.ai_provider,
        )

    async def send_message(
        self,
        body: ChatMessageRequest,
        current_user: dict[str, Any],
        *,
        session_id_override: str | None = None,
    ) -> ChatMessageResponse:
        """Process a chat prompt, ground with PII-free reports, and save to chat_sessions."""
        target_session_id = session_id_override or body.session_id
        existing_session: dict[str, Any] | None = None

        if target_session_id:
            existing_session = self._repo.find_session_by_id(target_session_id)
            if not existing_session:
                raise AdminServiceError(
                    code="chat_session_not_found",
                    message="Chat session not found.",
                    status_code=404,
                )
            profile_id = self._authorize_profile(current_user, existing_session.get("profile_id"))
        else:
            profile_id = self._authorize_profile(current_user, body.profile_id)

        requested_report_ids = [r.strip() for r in body.linked_report_ids if r.strip()]
        existing_report_ids = (
            list(existing_session.get("linked_report_ids") or []) if existing_session else []
        )
        effective_report_ids = list(dict.fromkeys([*existing_report_ids, *requested_report_ids]))

        reports = self._repo.list_pii_free_reports(
            profile_id=profile_id,
            report_ids=effective_report_ids or None,
        )
        sanitized_context = sanitize_report_context(reports)
        resolved_report_ids = [r["report_id"] for r in sanitized_context if r["report_id"]]

        safety_flagged = detect_safety_flag(body.message)
        history = list(existing_session.get("messages") or []) if existing_session else []

        reply = await self._generate_reply(
            message=body.message,
            reports_context=sanitized_context,
            history=history,
            safety_flagged=safety_flagged,
        )

        now = utc_now()
        turn_messages = [
            {
                "role": "user",
                "content": body.message,
                "created_at": now,
            },
            {
                **reply.model_dump(),
                "created_at": now,
            },
        ]

        if existing_session:
            updated = self._repo.append_messages(
                target_session_id or "",
                turn_messages,
                linked_report_ids=resolved_report_ids,
                safety_flagged=safety_flagged,
                updated_at=now,
            )
            session_doc = updated or existing_session
        else:
            new_session_id = f"chat_sess_{uuid4().hex[:12]}"
            session_doc = self._repo.insert_session(
                {
                    "_id": new_session_id,
                    "profile_id": profile_id,
                    "user_id": str(current_user["_id"]),
                    "title": _build_session_title(body.message),
                    "linked_report_ids": resolved_report_ids,
                    "safety_flagged": safety_flagged,
                    "messages": turn_messages,
                    "created_at": now,
                    "updated_at": now,
                }
            )

        return ChatMessageResponse(
            session_id=str(session_doc["_id"]),
            profile_id=str(session_doc["profile_id"]),
            title=str(session_doc.get("title") or "AI Health Chat"),
            linked_report_ids=list(session_doc.get("linked_report_ids") or []),
            safety_flagged=bool(session_doc.get("safety_flagged", False)),
            reply=reply,
            message_count=len(session_doc.get("messages") or []),
            updated_at=str(session_doc.get("updated_at") or to_iso_utc(now)),
        )

    def list_sessions(
        self,
        current_user: dict[str, Any],
        profile_id: str | None = None,
    ) -> list[ChatSessionSummary]:
        """List chat sessions for the user's authorized health profile."""
        authorized_profile_id = self._authorize_profile(current_user, profile_id)
        docs = self._repo.list_sessions_by_profile(authorized_profile_id)
        summaries: list[ChatSessionSummary] = []
        for doc in docs:
            messages = list(doc.get("messages") or [])
            last_content = str(messages[-1].get("content", "")) if messages else ""
            preview = last_content[:97] + "..." if len(last_content) > 100 else last_content
            summaries.append(
                ChatSessionSummary(
                    session_id=str(doc["_id"]),
                    profile_id=str(doc["profile_id"]),
                    title=str(doc.get("title") or "AI Health Chat"),
                    linked_report_ids=list(doc.get("linked_report_ids") or []),
                    safety_flagged=bool(doc.get("safety_flagged", False)),
                    message_count=len(messages),
                    last_message_preview=preview,
                    updated_at=str(doc.get("updated_at") or ""),
                )
            )
        return summaries

    def get_session(
        self,
        session_id: str,
        current_user: dict[str, Any],
    ) -> dict[str, Any]:
        """Return a single chat session with full messages after ownership verification."""
        session = self._repo.find_session_by_id(session_id)
        if not session:
            raise AdminServiceError(
                code="chat_session_not_found",
                message="Chat session not found.",
                status_code=404,
            )
        self._authorize_profile(current_user, session.get("profile_id"))
        return session


def get_chat_service(
    repo: ChatRepository = Depends(get_chat_repository),
    settings: Settings = Depends(get_settings),
) -> ChatService:
    """FastAPI dependency provider for ChatService."""
    return ChatService(repo=repo, settings=settings)
