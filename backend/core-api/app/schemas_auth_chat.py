"""Validated Pydantic schemas for BioLens Auth and AI Health Chat endpoints."""

from __future__ import annotations

import re
from typing import Any

from pydantic import AliasChoices, BaseModel, ConfigDict, Field, field_validator

EMAIL_REGEX = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
USERNAME_REGEX = re.compile(r"^[a-z0-9][a-z0-9._]{2,29}$")
MAX_PASSWORD_BYTES = 72


def _clean_required(value: str, field_name: str, min_len: int) -> str:
    cleaned = value.strip()
    if len(cleaned) < min_len:
        raise ValueError(f"{field_name} must contain at least {min_len} non-whitespace characters.")
    return cleaned


class SignupRequest(BaseModel):
    """Payload to register a new BioLens patient user and auto-create a self profile."""

    full_name: str = Field(min_length=2, max_length=120)
    username: str = Field(min_length=3, max_length=30)
    email: str = Field(min_length=5, max_length=120)
    password: str = Field(min_length=8, max_length=72)
    age: int | None = Field(default=None, ge=0, le=130)
    sex: str | None = Field(default=None, max_length=32)
    weight_kg: float | None = Field(default=None, gt=0, le=500)
    blood_type: str | None = Field(default=None, max_length=10)

    @field_validator("full_name")
    @classmethod
    def validate_full_name(cls, value: str) -> str:
        return _clean_required(value, "full_name", 2)

    @field_validator("username")
    @classmethod
    def validate_username(cls, value: str) -> str:
        cleaned = value.strip().lower()
        if not USERNAME_REGEX.match(cleaned):
            raise ValueError(
                "username must be 3-30 characters, start with a letter or digit, "
                "and contain only lowercase letters, numbers, dots, or underscores."
            )
        return cleaned

    @field_validator("email")
    @classmethod
    def validate_email(cls, value: str) -> str:
        cleaned = value.strip().lower()
        if not EMAIL_REGEX.match(cleaned):
            raise ValueError("Please provide a valid email address.")
        return cleaned

    @field_validator("password")
    @classmethod
    def validate_password(cls, value: str) -> str:
        if len(value.encode("utf-8")) > MAX_PASSWORD_BYTES:
            raise ValueError(f"password must not exceed {MAX_PASSWORD_BYTES} UTF-8 bytes.")
        if not any(ch.isalpha() for ch in value) or not any(ch.isdigit() for ch in value):
            raise ValueError("password must contain at least one letter and one number.")
        return value

    @field_validator("sex", "blood_type")
    @classmethod
    def normalize_optional_str(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        return cleaned or None


class LoginRequest(BaseModel):
    """Credentials for user login (accepts email or username)."""

    model_config = ConfigDict(populate_by_name=True)

    identifier: str = Field(
        min_length=2,
        max_length=120,
        validation_alias=AliasChoices("identifier", "email", "username"),
    )
    password: str = Field(min_length=1, max_length=128)

    @field_validator("identifier")
    @classmethod
    def validate_identifier(cls, value: str) -> str:
        return _clean_required(value, "identifier", 2).lower()


class AuthTokenResponse(BaseModel):
    """Issued Bearer JWT alongside safe user metadata and self health profile."""

    access_token: str
    token_type: str = "bearer"
    expires_in_minutes: int
    user: dict[str, Any]
    profile: dict[str, Any] | None = None


class AuthMeResponse(BaseModel):
    """Current authenticated user and self health profile response."""

    user: dict[str, Any]
    profile: dict[str, Any] | None = None


class ChatMessageRequest(BaseModel):
    """Payload to send a user prompt to BioLens AI Health Chat."""

    message: str = Field(min_length=1, max_length=2000)
    session_id: str | None = Field(default=None, max_length=80)
    profile_id: str | None = Field(default=None, max_length=80)
    linked_report_ids: list[str] = Field(default_factory=list, max_length=10)

    @field_validator("message")
    @classmethod
    def validate_message(cls, value: str) -> str:
        return _clean_required(value, "message", 1)

    @field_validator("session_id", "profile_id")
    @classmethod
    def normalize_optional_id(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        return cleaned or None


class ChatAssistantReply(BaseModel):
    """Structured AI Health Chat assistant reply matching mobile & web contracts."""

    role: str = "assistant"
    content: str
    comparison_bullets: list[str] = Field(default_factory=list)
    meal_tip: str | None = None
    has_disclaimer: bool = True
    disclaimer: str
    safety_flagged: bool = False
    provider: str = "mock"


class ChatMessageResponse(BaseModel):
    """Response after persisting a user prompt and AI reply turn."""

    session_id: str
    profile_id: str
    title: str
    linked_report_ids: list[str] = Field(default_factory=list)
    safety_flagged: bool = False
    reply: ChatAssistantReply
    message_count: int
    updated_at: str


class ChatSessionSummary(BaseModel):
    """Lightweight summary of a chat session for list views."""

    session_id: str
    profile_id: str
    title: str
    linked_report_ids: list[str] = Field(default_factory=list)
    safety_flagged: bool = False
    message_count: int
    last_message_preview: str = ""
    updated_at: str
