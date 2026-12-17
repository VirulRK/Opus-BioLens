"""Pydantic request and response schemas for BioLens v2."""
from __future__ import annotations

from typing import Any, Literal

from pydantic import BaseModel, Field


class TokenBox(BaseModel):
    text: str
    masked_text: str | None = None
    confidence: float
    level: Literal["high", "medium"]
    # Coordinates mapped back to the ORIGINAL uploaded page image (pixels)
    bbox: list[float] = Field(..., description="[x0, y0, x1, y1] in original image pixels")


class ProblemRegion(BaseModel):
    reason: Literal[
        "localized_blur",
        "localized_shadow",
        "flash_glare",
        "unrecognized_text_region",
    ]
    bbox: list[float] = Field(..., description="[x0, y0, x1, y1] in original image pixels")
    score: float | None = None


class MaskedRow(BaseModel):
    page: int
    row_index: int
    column_group: int = 0
    text: str
    confidence: float | None
    needs_review: bool = False


class PageDiagnostic(BaseModel):
    page: int
    method: Literal["digital_pdf", "ocr"]
    width: int
    height: int
    quality: dict[str, Any] = Field(default_factory=dict)
    warnings: list[str] = Field(default_factory=list)
    tokens: list[TokenBox] = Field(default_factory=list)
    problem_regions: list[ProblemRegion] = Field(default_factory=list)
    preview_data_url: str | None = None  # Original page PNG data URL for dev overlay UI


class OwnershipResult(BaseModel):
    status: Literal[
        "verified",
        "family_profile",
        "mismatch_warning",
        "unverifiable_no_header",
    ]
    extracted_fields: dict[str, str | None] = Field(default_factory=dict)
    matched_profile: str | None = None
    notes: list[str] = Field(default_factory=list)


class BiomarkerItem(BaseModel):
    name: str
    value_raw: str
    value_numeric: float | None = None
    operator: Literal["<", ">", "<=", ">=", None] = None
    unit: str | None = None
    reference_range: str | None = None
    status: Literal["low", "normal", "high", "abnormal", "unknown"] = "unknown"
    previous_value: str | None = None
    row_confidence: float | None = None
    needs_review: bool = False
    issues: list[str] = Field(default_factory=list)


class LabOrigin(BaseModel):
    lab_name: str | None = None
    report_date: str | None = None
    report_id: str | None = None
    address: str | None = None
    email: str | None = None
    contact: str | None = None


class AIPayload(BaseModel):
    """The EXACT PII-free payload sent to the Frontier AI for structured extraction."""

    report_hash: str
    page_count: int
    is_medical_report: bool = True
    has_unreadable_regions: bool
    unreadable_region_count: int
    quality_decision: Literal["accepted", "retake_required"] = "accepted"
    redaction_counts: dict[str, int]
    masked_rows: list[MaskedRow]


class ExtractResponse(BaseModel):
    saved_id: str | None = None
    filename: str | None = None
    report_hash: str
    duplicate_detected: bool = False
    file_type: str
    ocr_engine: str = "ocria-nano-1"
    is_medical_report: bool = True
    quality_decision: Literal["accepted", "retake_required"] = "accepted"
    retake_reason: str | None = None
    timings_ms: dict[str, float]
    warnings: list[str]
    ownership: OwnershipResult
    redaction_counts: dict[str, int]
    ai_payload: AIPayload
    lab_origin: LabOrigin
    biomarkers: list[BiomarkerItem]
    needs_review_count: int
    pages: list[PageDiagnostic] = Field(default_factory=list)
    raw_rows: list[str] = Field(default_factory=list)


class ConfirmReportRequest(BaseModel):
    report_hash: str
    lab_origin: LabOrigin
    biomarkers: list[BiomarkerItem]
    patient_context: dict[str, str | None] = Field(default_factory=dict)
    ownership_status: str = "verified"


class SavedReportResponse(BaseModel):
    id: str
    user_id: str
    report_hash: str
    lab_origin: LabOrigin
    biomarkers: list[BiomarkerItem]
    patient_context: dict[str, str | None] = Field(default_factory=dict)
    ownership_status: str
    analysis: dict[str, Any] | None = None
    created_at: str


class OutOfRangeExplanation(BaseModel):
    name: str
    value: str
    reference_range: str
    status: Literal["low", "high", "abnormal"]
    explanation: str


class AnalysisDetails(BaseModel):
    summary: str
    urgency: Literal["low", "moderate", "high"]
    out_of_range_explanations: list[OutOfRangeExplanation] = Field(default_factory=list)
    personalized_suggestions: list[str] = Field(default_factory=list)
    disclaimer: str


class AnalysisResponse(BaseModel):
    report_id: str
    cached: bool
    provider: str
    report_type: str
    lab_origin: LabOrigin | None = None
    biomarkers: list[BiomarkerItem] = Field(default_factory=list)
    analysis: AnalysisDetails