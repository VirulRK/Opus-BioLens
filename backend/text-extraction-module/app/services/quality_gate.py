from __future__ import annotations

import re

from app.config import Settings, get_settings
from app.schemas import PageExtraction, QualityAssessment, QualityDecision
from app.services.image_preprocessor import ImageClarityMetrics

_WORD_RE = re.compile(r"[A-Za-z0-9]{2,}")


def evaluate_extraction_quality(
    pages: list[PageExtraction],
    full_text: str,
    clarity: ImageClarityMetrics | None = None,
    settings: Settings | None = None,
) -> QualityAssessment:
    """Privacy-first 2-outcome medical quality gate for OCR & PDF extraction.

    Decisions:
      - "accepted": Clear, complete, shadow-free, high-confidence text -> pass to Presidio.
      - "retake_required": Blank/no-text, shadow/glare, blur, or low confidence -> block
        from Presidio and ask the user to retake/re-upload (never send raw PII to external AI).
    """
    cfg = settings or get_settings()

    all_lines = [ln for pg in pages for ln in pg.lines]
    total_lines = len(all_lines)
    alnum_count = sum(1 for ch in full_text if ch.isalnum())
    word_count = len(_WORD_RE.findall(full_text))

    if total_lines > 0:
        confs = [float(ln.confidence) for ln in all_lines]
        raw_avg = round(sum(confs) / len(confs), 4)
        min_line_conf = round(min(confs), 4)
        low_conf_lines = sum(1 for c in confs if c < cfg.ocr_line_low_confidence)
        low_conf_ratio = round(low_conf_lines / total_lines, 4)
    else:
        raw_avg = 0.0
        min_line_conf = 0.0
        low_conf_lines = 0
        low_conf_ratio = 0.0

    reasons: list[str] = []
    has_blurry = bool(clarity and clarity.has_blurry_regions)
    has_shadow = bool(clarity and clarity.has_shadow_or_uneven_lighting)
    global_sharp = clarity.global_sharpness if clarity else None
    blurry_tiles = clarity.blurry_tile_count if clarity else 0
    shadow_tiles = clarity.shadow_tile_count if clarity else 0
    dark_ratio = clarity.dark_pixel_ratio if clarity else 0.0

    if clarity:
        reasons.extend(clarity.warnings)

    # Gate 1: No / Insufficient Text
    if alnum_count < cfg.ocr_min_alnum_chars or word_count < cfg.ocr_min_words:
        reasons.append(
            f"Insufficient readable text detected ({alnum_count} alphanumeric chars, {word_count} words; "
            f"minimum required: {cfg.ocr_min_alnum_chars} chars and {cfg.ocr_min_words} words)."
        )
        return QualityAssessment(
            decision="retake_required",
            readyForPresidio=False,
            userActionMessage=(
                "No readable laboratory report text was detected. Please retake a clear, "
                "well-lit photo showing the entire report, or upload a valid PDF."
            ),
            rawAverageConfidence=raw_avg,
            effectiveConfidence=0.0,
            alnumCharCount=alnum_count,
            wordCount=word_count,
            totalLines=total_lines,
            lowConfidenceLineCount=low_conf_lines,
            lowConfidenceRatio=low_conf_ratio,
            minLineConfidence=min_line_conf,
            globalSharpness=global_sharp,
            blurryTileCount=blurry_tiles,
            hasBlurryRegions=has_blurry,
            hasShadowOrUnevenLighting=has_shadow,
            shadowTileCount=shadow_tiles,
            darkPixelRatio=dark_ratio,
            reasons=reasons,
        )

    # Gate 2: Effective Confidence (penalize weak lines, blur, and shadows)
    effective_conf = raw_avg

    if low_conf_ratio > 0.0:
        effective_conf *= max(0.35, 1.0 - (0.75 * low_conf_ratio))

    if min_line_conf < 0.50:
        effective_conf = min(effective_conf, round((raw_avg + min_line_conf) / 2.0, 4))
        reasons.append(
            f"Some lines have very low OCR confidence (lowest line: {int(min_line_conf * 100)}%)."
        )

    if low_conf_ratio > cfg.ocr_max_low_conf_line_ratio:
        reasons.append(
            f"{low_conf_lines} of {total_lines} lines ({int(low_conf_ratio * 100)}%) fell below "
            f"the {int(cfg.ocr_line_low_confidence * 100)}% line confidence threshold."
        )

    if has_blurry:
        effective_conf = min(effective_conf, round(effective_conf * 0.72, 4))

    if has_shadow:
        shadow_penalty = max(0.45, 0.70 - (0.05 * min(4, shadow_tiles)))
        effective_conf = min(effective_conf, round(effective_conf * shadow_penalty, 4))

    if clarity and (clarity.is_too_dark or clarity.is_overexposed):
        effective_conf = min(effective_conf, round(effective_conf * 0.65, 4))

    effective_conf = round(max(0.0, min(1.0, effective_conf)), 4)

    # Gate 3: Strict 2-Outcome Decision (Pass to Presidio OR Retake)
    needs_retake = (
        effective_conf < cfg.ocr_accept_confidence
        or has_blurry
        or has_shadow
        or low_conf_ratio > cfg.ocr_max_low_conf_line_ratio
        or min_line_conf < 0.50
        or (clarity is not None and (clarity.is_too_dark or clarity.is_overexposed))
    )

    decision: QualityDecision
    if needs_retake:
        decision = "retake_required"
        ready_for_presidio = False
        if has_shadow:
            user_msg = (
                "Shadows or uneven lighting are covering part of this report. "
                "OCR can silently miss medical values in dark areas — please retake in bright, even light with no shadows."
            )
        elif has_blurry:
            user_msg = (
                "Parts of this photo appear blurry or out of focus. "
                "Please hold the camera steady and retake a sharp photo of the full report."
            )
        else:
            user_msg = (
                "OCR confidence is too low to read the entire report reliably. "
                "To avoid missing medical details, please retake a clearer photo or upload the original digital PDF."
            )
    else:
        decision = "accepted"
        ready_for_presidio = True
        user_msg = "Full text extracted clearly and verified — ready for Presidio anonymization."

    return QualityAssessment(
        decision=decision,
        readyForPresidio=ready_for_presidio,
        userActionMessage=user_msg,
        rawAverageConfidence=raw_avg,
        effectiveConfidence=effective_conf,
        alnumCharCount=alnum_count,
        wordCount=word_count,
        totalLines=total_lines,
        lowConfidenceLineCount=low_conf_lines,
        lowConfidenceRatio=low_conf_ratio,
        minLineConfidence=min_line_conf,
        globalSharpness=global_sharp,
        blurryTileCount=blurry_tiles,
        hasBlurryRegions=has_blurry,
        hasShadowOrUnevenLighting=has_shadow,
        shadowTileCount=shadow_tiles,
        darkPixelRatio=dark_ratio,
        reasons=reasons,
    )
