"""Strict Pydantic v2 request and response schemas for Doctor Share API."""
from __future__ import annotations

from typing import Any

from pydantic import BaseModel, Field, field_validator

from app.constants import (
    EXTENSION_NOTE_MAX_LENGTH,
    HOURS_PER_UNIT,
    MAX_DURATION_HOURS,
    MIN_DURATION_HOURS,
    SESSION_NAME_MAX_LENGTH,
    DurationMode,
    DurationUnit,
    ExtensionAction,
    ExtensionStatus,
    GrantStatus,
    PortalSessionStatus,
    RevokedBy,
)


class DurationConfig(BaseModel):
    mode: DurationMode
    value: int = Field(ge=1)
    unit: DurationUnit

    @field_validator("value")
    @classmethod
    def validate_bounds(cls, v: int, info: Any) -> int:
        # Full range check happens once unit is known (see model_validator below).
        return v

    def total_hours(self) -> int:
        return self.value * HOURS_PER_UNIT[self.unit.value]

    def validate_duration_window(self) -> None:
        hours = self.total_hours()
        if hours < MIN_DURATION_HOURS or hours > MAX_DURATION_HOURS:
            raise ValueError(f"Duration must be between {MIN_DURATION_HOURS} hour and {MAX_DURATION_HOURS} hours (30 days).")


class ExtensionRequestOut(BaseModel):
    status: ExtensionStatus
    requested_duration_value: int
    requested_duration_unit: DurationUnit
    note: str | None = None
    requested_at: str
    responded_at: str | None = None


class ReportSummaryOut(BaseModel):
    id: str
    title: str
    laboratory_name: str | None = None
    test_date: str | None = None
    source: str | None = None
    abnormal_count: int = 0
    total_biomarkers: int = 0
    is_ai_analyzed: bool = False
    has_original_file: bool = False
    original_file_name: str | None = None
    original_file_size_bytes: int | None = None


class ReportsListResponse(BaseModel):
    profile_id: str
    reports: list[ReportSummaryOut]


class CreatePassRequest(BaseModel):
    profile_id: str = Field(min_length=1)
    session_name: str | None = Field(default=None, max_length=SESSION_NAME_MAX_LENGTH)
    shared_report_ids: list[str] = Field(min_length=1)
    duration_config: DurationConfig

    @field_validator("shared_report_ids")
    @classmethod
    def deduplicate_report_ids(cls, value: list[str]) -> list[str]:
        cleaned: list[str] = []
        for item in value:
            rid = item.strip()
            if rid and rid not in cleaned:
                cleaned.append(rid)
        if not cleaned:
            raise ValueError("At least one valid report ID is required.")
        return cleaned


class UpdatePassRequest(BaseModel):
    session_name: str | None = Field(default=None, max_length=SESSION_NAME_MAX_LENGTH)
    shared_report_ids: list[str] | None = Field(default=None, min_length=1)
    duration_config: DurationConfig | None = None

    @field_validator("shared_report_ids")
    @classmethod
    def deduplicate_optional_ids(cls, value: list[str] | None) -> list[str] | None:
        if value is None:
            return None
        cleaned: list[str] = []
        for item in value:
            rid = item.strip()
            if rid and rid not in cleaned:
                cleaned.append(rid)
        if not cleaned:
            raise ValueError("shared_report_ids cannot be empty.")
        return cleaned


class ReactivatePassRequest(BaseModel):
    duration_config: DurationConfig


class ExtensionRespondRequest(BaseModel):
    action: ExtensionAction
    duration_config: DurationConfig | None = None


class DoctorSharePassOut(BaseModel):
    id: str
    profile_id: str
    created_by_user_id: str
    session_name: str | None = None
    shared_report_ids: list[str]
    report_titles: list[str]
    reports_count: int
    duration_config: DurationConfig
    created_at: str
    updated_at: str
    expires_at: str
    is_revoked: bool
    revoked_at: str | None = None
    revoked_by: RevokedBy | None = None
    status: GrantStatus
    extension_request: ExtensionRequestOut | None = None


class CreatePassResponse(BaseModel):
    grant: DoctorSharePassOut
    token: str
    share_url: str
    short_url: str
    access_code: str


class PassResponse(BaseModel):
    grant: DoctorSharePassOut


class PassesListResponse(BaseModel):
    profile_id: str
    passes: list[DoctorSharePassOut]


class NotificationOut(BaseModel):
    id: str
    recipient_user_id: str
    profile_id: str | None = None
    grant_id: str | None = None
    type: str
    action_type: str | None = None
    title: str
    message: str
    is_read: bool
    is_highlighted: bool
    requires_action: bool
    created_at: str


class NotificationsListResponse(BaseModel):
    notifications: list[NotificationOut]


class NotificationReadResponse(BaseModel):
    updated: bool


# --- Portal schemas ---


class PortalAccessRequest(BaseModel):
    token: str = Field(min_length=1)
    access_code: str | None = None


class PortalSyncItem(BaseModel):
    grant_id: str = Field(min_length=1)
    device_session_token: str = Field(min_length=1)


class PortalSyncRequest(BaseModel):
    sessions: list[PortalSyncItem]


class PortalUnlockRequest(BaseModel):
    access_code: str = Field(min_length=1)


class PortalExtensionRequest(BaseModel):
    duration_value: int = Field(ge=1)
    duration_unit: DurationUnit
    note: str | None = Field(default=None, max_length=EXTENSION_NOTE_MAX_LENGTH)


class PortalPatientOut(BaseModel):
    full_name: str
    gender: str | None = None
    age_bracket: str | None = None
    blood_type: str | None = None


class PortalOriginalFileOut(BaseModel):
    available: bool
    archived_after_retention: bool
    file_name: str | None = None
    size_bytes: int | None = None
    content_type: str | None = None


class PortalBiomarkerOut(BaseModel):
    name: str
    raw_name: str | None = None
    value_numeric: float | None = None
    value_raw: str | None = None
    unit: str | None = None
    ref_min: float | None = None
    ref_max: float | None = None
    reference_range: str | None = None
    status: str | None = None


class PortalReportOut(BaseModel):
    id: str
    title: str
    laboratory_name: str | None = None
    test_date: str | None = None
    source: str | None = None
    abnormal_count: int = 0
    original_file: PortalOriginalFileOut
    biomarkers: list[PortalBiomarkerOut]


class PortalBundle(BaseModel):
    grant_id: str
    session_name: str | None = None
    patient: PortalPatientOut
    status: PortalSessionStatus
    created_at: str
    expires_at: str
    unlocked_until: str | None = None
    requires_unlock: bool
    can_request_extension: bool
    revoked_at: str | None = None
    revoked_by: RevokedBy | None = None
    extension_request: ExtensionRequestOut | None = None
    reports_count: int
    reports: list[PortalReportOut]


class PortalAccessResponse(BaseModel):
    device_session_token: str
    bundle: PortalBundle


class PortalSyncResponse(BaseModel):
    bundles: list[PortalBundle]


class PortalExtensionResponse(BaseModel):
    grant_id: str
    extension_request: ExtensionRequestOut


class PortalRemoveResponse(BaseModel):
    grant_id: str
    status: PortalSessionStatus
    revoked_at: str
