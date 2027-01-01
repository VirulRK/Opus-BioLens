"""Pydantic request and response schemas for BioLens OCR + PII + Trends service."""
from __future__ import annotations

from typing import Any, Literal

from pydantic import BaseModel, Field


class TokenBox(BaseModel):
    text: str
    confidence: float
    level: Literal["high", "medium"]
    bbox: list[float] = Field(..., description="[x0, y0, x1, y1] in original image pixels")


class ProblemRegion(BaseModel):
    reason: Literal[
        "localized_blur",
        "localized_shadow",
        "flash_glare",
        "localized_faded",
        "low_confidence_region",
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
    preview_data_url: str | None = None


class BiomarkerItem(BaseModel):
    canonical_key: str | None = None
    loinc_code: str | None = None
    category: str | None = None
    name: str
    raw_name: str | None = None
    value_raw: str
    value_numeric: float | None = None
    canonical_value: float | None = None
    canonical_unit: str | None = None
    operator: Literal["<", ">", "<=", ">=", None] = None
    unit: str | None = None
    reference_range: str | None = None
    ref_min: float | None = None
    ref_max: float | None = None
    status: Literal["low", "normal", "high", "abnormal", "unknown"] = "unknown"
    is_high: bool = False
    is_low: bool = False
    user_confirmed: bool = False
    previous_value: str | None = None
    row_confidence: float | None = None
    needs_review: bool = False
    issues: list[str] = Field(default_factory=list)


class AIPayload(BaseModel):
    """The EXACT PII-free payload sent to the Frontier AI for structured extraction."""

    report_hash: str
    page_count: int
    quality_decision: Literal["accepted", "retake_required"] = "accepted"
    masked_rows: list[MaskedRow]


class ExtractResponse(BaseModel):
    saved_id: str | None = None
    filename: str | None = None
    title: str | None = None
    report_hash: str
    duplicate_detected: bool = False
    file_type: str
    ocr_engine: str = "azure-doc-intel"
    is_medical_report: bool = True
    quality_decision: Literal["accepted", "retake_required"] = "accepted"
    retake_reason: str | None = None
    timings_ms: dict[str, float]
    warnings: list[str]
    ai_payload: AIPayload
    test_date: str | None = None
    biomarkers: list[BiomarkerItem]
    needs_review_count: int
    pages: list[PageDiagnostic] = Field(default_factory=list)
    raw_rows: list[str] = Field(default_factory=list)


class ConfirmReportRequest(BaseModel):
    report_hash: str
    profile_id: str | None = None
    title: str | None = None
    source: str = "Manual Upload"
    test_date: str | None = None
    biomarkers: list[BiomarkerItem]
    patient_context: dict[str, str | None] = Field(default_factory=dict)


class UpdateReportRequest(BaseModel):
    title: str | None = None
    test_date: str | None = None
    biomarkers: list[BiomarkerItem] | None = None


class SavedReportResponse(BaseModel):
    id: str
    user_id: str
    profile_id: str | None = None
    title: str | None = None
    source: str = "Manual Upload"
    report_hash: str
    test_date: str | None = None
    abnormal_count: int = 0
    biomarkers: list[BiomarkerItem]
    patient_context: dict[str, str | None] = Field(default_factory=dict)
    analysis: dict[str, Any] | None = None
    created_at: str


class TrendPoint(BaseModel):
    observation_id: str
    report_id: str
    test_date: str
    label: str
    value: float
    unit: str | None = None
    ref_min: float | None = None
    ref_max: float | None = None
    lab_name: str | None = None
    status: Literal["low", "normal", "high", "abnormal", "unknown"] = "unknown"


class BiomarkerTrendResponse(BaseModel):
    profile_id: str
    canonical_key: str
    display_name: str
    loinc_code: str | None = None
    category: str | None = None
    unit: str | None = None
    ref_min: float | None = None
    ref_max: float | None = None
    reference_range: str | None = None
    has_minimum_data_points: bool
    direction: Literal["increasing", "decreasing", "stable", "insufficient_data"]
    net_change_pct: float | None = None
    points: list[TrendPoint] = Field(default_factory=list)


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
    test_date: str | None = None
    biomarkers: list[BiomarkerItem] = Field(default_factory=list)
    analysis: AnalysisDetails
