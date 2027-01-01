"""Validated Pydantic request and response schemas for BioLens System Admin REST API."""

from __future__ import annotations

import re
from typing import Any

from pydantic import BaseModel, Field, field_validator, model_validator

from app.constants import (
    MAX_DOCTOR_SHARE_DAYS,
    MAX_REASON_LENGTH,
    MAX_UPLOAD_MB,
    MIN_DOCTOR_SHARE_DAYS,
    MIN_REASON_LENGTH,
    MIN_UPLOAD_MB,
    BroadcastAudience,
    BroadcastSeverity,
    LabStatus,
    OcrStrictness,
    UserRole,
    UserStatus,
)

EMAIL_REGEX = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
PHONE_REGEX = re.compile(r"^[+\d][\d\s\-()]{6,24}$")
CANONICAL_KEY_REGEX = re.compile(r"^[a-z0-9_]{2,64}$")


def _strip_required(value: str, field_name: str, min_len: int) -> str:
    """Strip whitespace and enforce minimum non-blank length."""
    cleaned = value.strip()
    if len(cleaned) < min_len:
        raise ValueError(f"{field_name} must contain at least {min_len} non-whitespace characters.")
    return cleaned


class AdminLoginRequest(BaseModel):
    """Credentials for system_admin authentication (accepts email or username)."""

    email: str = Field(min_length=2, max_length=120)
    password: str = Field(min_length=1, max_length=128)

    @field_validator("email")
    @classmethod
    def validate_identifier(cls, value: str) -> str:
        return _strip_required(value, "email", 2).lower()


class AdminLoginResponse(BaseModel):
    """Authenticated system_admin token response."""

    access_token: str
    token_type: str = "bearer"
    admin: dict[str, Any]


class HealthResponse(BaseModel):
    """Service liveness and configuration response."""

    status: str
    service: str
    db_name: str
    mongo_configured: bool


class OverviewResponse(BaseModel):
    """High-level platform governance counts."""

    users_total: int
    users_active: int
    labs_verified: int
    labs_pending: int
    tickets_open: int
    catalog_count: int
    grants_active: int
    reports_total: int
    lab_deliveries_total: int
    admin_id: str


class LabBranchSchema(BaseModel):
    """Physical branch metadata for a partner diagnostic laboratory."""

    branch_name: str = Field(min_length=2, max_length=120)
    city: str = Field(min_length=2, max_length=80)
    phone: str = Field(min_length=7, max_length=25)


class LabCreateRequest(BaseModel):
    """Payload to register a new partner laboratory."""

    name: str = Field(min_length=2, max_length=140)
    accreditation_number: str = Field(min_length=2, max_length=64)
    contact_email: str = Field(max_length=120)
    contact_phone: str = Field(max_length=25)
    status: LabStatus = LabStatus.PENDING
    branches: list[LabBranchSchema] = Field(default_factory=list)

    @field_validator("name", "accreditation_number")
    @classmethod
    def validate_non_blank(cls, value: str) -> str:
        return _strip_required(value, "field", 2)

    @field_validator("contact_email")
    @classmethod
    def validate_email(cls, value: str) -> str:
        cleaned = value.strip().lower()
        if not EMAIL_REGEX.match(cleaned):
            raise ValueError("Invalid laboratory contact email address.")
        return cleaned

    @field_validator("contact_phone")
    @classmethod
    def validate_phone(cls, value: str) -> str:
        cleaned = value.strip()
        if not PHONE_REGEX.match(cleaned):
            raise ValueError("Invalid laboratory contact phone number.")
        return cleaned


class LabStatusUpdateRequest(BaseModel):
    """Payload to approve, suspend, or return a laboratory to pending."""

    status: LabStatus
    reason: str = Field(min_length=MIN_REASON_LENGTH, max_length=MAX_REASON_LENGTH)

    @field_validator("reason")
    @classmethod
    def validate_reason(cls, value: str) -> str:
        return _strip_required(value, "reason", MIN_REASON_LENGTH)


class LabAdminAssignRequest(BaseModel):
    """Payload to assign a user as a Lab Admin for a laboratory."""

    user_id: str = Field(min_length=2, max_length=80)


class UserStatusUpdateRequest(BaseModel):
    """Payload to activate or disable a user account."""

    status: UserStatus
    reason: str = Field(min_length=MIN_REASON_LENGTH, max_length=MAX_REASON_LENGTH)

    @field_validator("reason")
    @classmethod
    def validate_reason(cls, value: str) -> str:
        return _strip_required(value, "reason", MIN_REASON_LENGTH)


class UserRoleUpdateRequest(BaseModel):
    """Payload to update a user's RBAC role and optional linked laboratory."""

    role: UserRole
    lab_id: str | None = Field(default=None, max_length=80)
    reason: str = Field(min_length=MIN_REASON_LENGTH, max_length=MAX_REASON_LENGTH)

    @field_validator("reason")
    @classmethod
    def validate_reason(cls, value: str) -> str:
        return _strip_required(value, "reason", MIN_REASON_LENGTH)

    @model_validator(mode="after")
    def validate_lab_assignment(self) -> UserRoleUpdateRequest:
        if self.role == UserRole.LAB_ADMIN and not (self.lab_id and self.lab_id.strip()):
            raise ValueError("lab_id is required when assigning the lab_admin role.")
        return self


class BiomarkerUpsertRequest(BaseModel):
    """Payload to create or update a canonical biomarker dictionary record."""

    canonical_key: str = Field(min_length=2, max_length=64)
    display_name: str = Field(min_length=2, max_length=120)
    loinc_code: str = Field(min_length=2, max_length=32)
    category: str = Field(default="General", min_length=2, max_length=80)
    default_unit: str = Field(min_length=1, max_length=32)
    ref_min: float | None = None
    ref_max: float | None = None
    synonyms: list[str] = Field(default_factory=list, max_length=100)
    unit_conversions: dict[str, float] = Field(default_factory=dict)

    @field_validator("canonical_key")
    @classmethod
    def validate_canonical_key(cls, value: str) -> str:
        cleaned = value.strip().lower().replace(" ", "_")
        if not CANONICAL_KEY_REGEX.match(cleaned):
            raise ValueError(
                "canonical_key must contain only lowercase letters, numbers, and underscores."
            )
        return cleaned

    @model_validator(mode="after")
    def validate_ref_range(self) -> BiomarkerUpsertRequest:
        if self.ref_min is not None and self.ref_max is not None and self.ref_min > self.ref_max:
            raise ValueError("ref_min cannot be greater than ref_max.")
        return self


class SynonymAddRequest(BaseModel):
    """Payload to map an unmatched OCR label onto a canonical biomarker."""

    synonym: str = Field(min_length=1, max_length=120)

    @field_validator("synonym")
    @classmethod
    def validate_synonym(cls, value: str) -> str:
        return _strip_required(value, "synonym", 1)


class BiomarkerDeleteRequest(BaseModel):
    """Audit reason required when deleting a catalog entry."""

    reason: str = Field(min_length=MIN_REASON_LENGTH, max_length=MAX_REASON_LENGTH)

    @field_validator("reason")
    @classmethod
    def validate_reason(cls, value: str) -> str:
        return _strip_required(value, "reason", MIN_REASON_LENGTH)


class TicketReplyRequest(BaseModel):
    """Payload for a system admin replying to and optionally resolving a support ticket."""

    admin_reply: str = Field(min_length=2, max_length=2000)
    is_resolved: bool = True

    @field_validator("admin_reply")
    @classmethod
    def validate_reply(cls, value: str) -> str:
        return _strip_required(value, "admin_reply", 2)


class RevokeGrantRequest(BaseModel):
    """Audit reason required for emergency Doctor Share pass revocation."""

    reason: str = Field(min_length=MIN_REASON_LENGTH, max_length=MAX_REASON_LENGTH)

    @field_validator("reason")
    @classmethod
    def validate_reason(cls, value: str) -> str:
        return _strip_required(value, "reason", MIN_REASON_LENGTH)


class RevokeGrantResponse(BaseModel):
    """Confirmation payload after revoking a Doctor Share grant."""

    status: str
    grant_id: str
    revoked_at: str


class BroadcastRequest(BaseModel):
    """Payload to dispatch a system-wide notification broadcast."""

    title: str = Field(min_length=2, max_length=140)
    message: str = Field(min_length=2, max_length=1000)
    audience: BroadcastAudience = BroadcastAudience.ALL_USERS
    severity: BroadcastSeverity = BroadcastSeverity.INFO

    @field_validator("title", "message")
    @classmethod
    def validate_text(cls, value: str) -> str:
        return _strip_required(value, "field", 2)


class BroadcastResponse(BaseModel):
    """Confirmation payload after dispatching a broadcast."""

    status: str
    recipient_count: int
    created_at: str


class PlatformConfigRequest(BaseModel):
    """Validated platform-wide operational configuration update."""

    maintenance_mode: bool = False
    maintenance_banner: str = Field(default="", max_length=300)
    ai_enrichment_enabled: bool = True
    max_upload_mb: int = Field(default=10, ge=MIN_UPLOAD_MB, le=MAX_UPLOAD_MB)
    max_doctor_share_days: int = Field(
        default=7, ge=MIN_DOCTOR_SHARE_DAYS, le=MAX_DOCTOR_SHARE_DAYS
    )
    ocr_clarity_strictness: OcrStrictness = OcrStrictness.STANDARD
    enforce_ai_disclaimer: bool = True
    reason: str = Field(min_length=MIN_REASON_LENGTH, max_length=MAX_REASON_LENGTH)

    @field_validator("reason")
    @classmethod
    def validate_reason(cls, value: str) -> str:
        return _strip_required(value, "reason", MIN_REASON_LENGTH)
