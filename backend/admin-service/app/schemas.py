"""Pydantic request/response schemas for BioLens System Admin REST API."""
from __future__ import annotations

from typing import Any, Literal

from pydantic import BaseModel, Field


class AdminLoginRequest(BaseModel):
    email: str
    password: str


class LabCreateRequest(BaseModel):
    lab_name: str = Field(min_length=2)
    accreditation_no: str = Field(min_length=2)
    email: str
    contact: str
    address: str = "Colombo, Sri Lanka"
    branches: list[str] = Field(default_factory=list)


class LabStatusUpdateRequest(BaseModel):
    status: Literal["verified", "pending", "suspended"]
    reason: str = Field(min_length=4)


class UserStatusUpdateRequest(BaseModel):
    status: Literal["active", "disabled"]
    reason: str = Field(min_length=4)


class UserRoleUpdateRequest(BaseModel):
    role: Literal["patient", "lab_admin", "system_admin"]
    lab_id: str | None = None
    reason: str = Field(min_length=4)


class BiomarkerUpsertRequest(BaseModel):
    canonical_key: str = Field(min_length=2)
    display_name: str = Field(min_length=2)
    loinc_code: str = Field(min_length=2)
    category: str = "General"
    canonical_unit: str
    default_ref_min: float
    default_ref_max: float
    synonyms: list[str] = Field(default_factory=list)
    unit_conversions: list[dict[str, Any]] = Field(default_factory=list)


class TicketReplyRequest(BaseModel):
    admin_reply: str = Field(min_length=2)
    is_resolved: bool = True


class RevokeGrantRequest(BaseModel):
    reason: str = Field(min_length=4)


class BroadcastRequest(BaseModel):
    title: str = Field(min_length=2)
    subtitle: str = Field(min_length=2)
    audience: Literal["all_users", "patients", "lab_admins"] = "all_users"
    icon_type: str = "labReport"


class PlatformConfigRequest(BaseModel):
    maintenance_mode: bool = False
    maintenance_banner: str = ""
    ai_enrichment_enabled: bool = True
    max_upload_mb: int = 10
    max_doctor_share_days: int = 7
    ocr_clarity_strictness: Literal["relaxed", "standard", "strict"] = "standard"
    enforce_ai_disclaimer: bool = True
    reason: str = Field(min_length=4)
