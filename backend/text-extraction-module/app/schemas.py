from __future__ import annotations

from typing import Any, Literal, Optional

import pydantic
from pydantic import BaseModel

PYDANTIC_V2 = pydantic.__version__.startswith("2.")


class BaseSchema(BaseModel):
    if PYDANTIC_V2:
        model_config = {"populate_by_name": True}
    else:
        class Config:
            allow_population_by_field_name = True


SubmissionMethod = Literal["pdf_upload", "photo_upload", "live_camera"]
QualityDecision = Literal["accepted", "retake_required"]


class ExtractedLine(BaseSchema):
    text: str
    confidence: float = 1.0
    bbox: Optional[list[list[float]]] = None


class PageExtraction(BaseSchema):
    pageNumber: int
    source: str  # "pymupdf" | "paddleocr" | "pymupdf+paddleocr"
    text: str
    confidence: float
    lineCount: int
    lines: list[ExtractedLine] = []


class QualityAssessment(BaseSchema):
    decision: QualityDecision
    readyForPresidio: bool
    userActionMessage: str
    rawAverageConfidence: float
    effectiveConfidence: float
    alnumCharCount: int
    wordCount: int
    totalLines: int
    lowConfidenceLineCount: int
    lowConfidenceRatio: float
    minLineConfidence: float
    globalSharpness: Optional[float] = None
    blurryTileCount: int = 0
    hasBlurryRegions: bool = False
    hasShadowOrUnevenLighting: bool = False
    shadowTileCount: int = 0
    darkPixelRatio: float = 0.0
    reasons: list[str] = []


class PresidioHandoffPayload(BaseSchema):
    """Standardized payload passed to the next stage (Presidio PII Anonymization).

    When the quality gate rejects a blank, blurry, shadowed, or low-confidence submission,
    `readyForPresidio` is False and `fullText` is cleared so partial medical text is
    never forwarded downstream. Raw unredacted reports are never sent to external AI.
    """

    reportId: str
    patientRef: Optional[str] = None
    filename: str
    fileType: str
    submissionMethod: SubmissionMethod
    extractedAt: str
    pageCount: int
    engineUsed: str
    overallConfidence: float
    qualityDecision: QualityDecision
    readyForPresidio: bool
    needsRetake: bool
    fullText: str
    pages: list[PageExtraction] = []
    warnings: list[str] = []


class PresidioForwardStatus(BaseSchema):
    forwarded: bool = False
    targetUrl: Optional[str] = None
    statusCode: Optional[int] = None
    detail: str = "Not configured — ready for manual copy/download or webhook URL in .env"
    presidioResponse: Optional[dict[str, Any]] = None


class IngestionResponse(BaseSchema):
    reportId: str
    storedFilePath: Optional[str] = None
    quality: QualityAssessment
    presidioPayload: PresidioHandoffPayload
    presidioHandoff: PresidioForwardStatus
