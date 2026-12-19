"""Image decoding (JPEG/PNG/HEIF), strict photo quality gates, tile-level defect maps,
and pastel-watermark suppression for colored printed text."""
from __future__ import annotations

import base64
from dataclasses import dataclass, field
from io import BytesIO
from typing import Any

import cv2
import numpy as np
from PIL import Image, ImageOps

from app.errors import ReportError

try:
    import pillow_heif

    pillow_heif.register_heif_opener()
    HEIF_SUPPORTED = True
except ImportError:
    HEIF_SUPPORTED = False

MAX_PIXELS = 60_000_000
MIN_SIDE = 400

# Whole-page thresholds (hard-reject catastrophic inputs; flag unclear/dark/too-light/blurry for definite retake)
BLUR_REJECT = 20.0
BLUR_WARN = 115.0
DARK_REJECT = 38.0
DARK_WARN = 115.0
CONTRAST_REJECT = 20.0
CONTRAST_WARN = 65.0
TOO_LIGHT_INK_P1_REJECT = 235.0  # Completely blank / totally blown-out white photo
TOO_LIGHT_INK_P1_WARN = 165.0    # Even darkest 1% ink pixels are pale / washed-out / overexposed

# Tile-level thresholds (for localized blur, shadow, flash glare, and faded ink)
TILE_ROWS = 6
TILE_COLS = 4
TILE_BLUR_MIN = 22.0  # Measured at 1000px-normalized scale so only genuinely severe localized blur triggers
TILE_SHADOW_BRIGHTNESS = 115.0
TILE_GLARE_RATIO = 0.42  # >=42% blown-out pixels (253..255) surrounded by darker paper
TILE_FADED_CONTRAST = 52.0  # Local (paper_p90 - ink_p2) below this on an ink-bearing tile = faded


@dataclass
class QualityReport:
    width: int
    height: int
    sharpness: float
    brightness: float
    contrast: float
    ink_darkness_p1: float = 0.0
    warnings: list[str] = field(default_factory=list)
    tile_defects: list[dict[str, Any]] = field(default_factory=list)

    def to_dict(self) -> dict[str, Any]:
        return {
            "width": self.width,
            "height": self.height,
            "sharpness": round(self.sharpness, 1),
            "brightness": round(self.brightness, 1),
            "contrast": round(self.contrast, 1),
            "ink_darkness_p1": round(self.ink_darkness_p1, 1),
            "tile_defect_count": len(self.tile_defects),
        }


def decode_image(data: bytes) -> np.ndarray:
    """Decode JPEG/PNG/WebP/HEIF/BMP/TIFF bytes into BGR numpy array honoring EXIF orientation
    and flattening transparent alpha channels onto a white background."""
    try:
        pil = Image.open(BytesIO(data))
        if pil.width * pil.height > MAX_PIXELS:
            raise ReportError("image_too_large", "Image exceeds maximum pixel limit.", 413)
        try:
            pil.seek(0)
        except Exception:
            pass
        pil = ImageOps.exif_transpose(pil)
        if pil.mode in ("RGBA", "LA") or (pil.mode == "P" and "transparency" in pil.info):
            bg = Image.new("RGB", pil.size, (255, 255, 255))
            rgba = pil.convert("RGBA")
            bg.paste(rgba, mask=rgba.split()[-1])
            pil = bg
        else:
            pil = pil.convert("RGB")
    except ReportError:
        raise
    except Exception as exc:
        if not HEIF_SUPPORTED and len(data) >= 12 and data[4:8] == b"ftyp":
            raise ReportError(
                "heif_decoder_missing",
                "HEIF/HEIC image detected, but pillow-heif is not installed on this server.",
                415,
            ) from exc
        raise ReportError("invalid_image", "Could not decode uploaded image.", 422) from exc
    return cv2.cvtColor(np.array(pil), cv2.COLOR_RGB2BGR)


def encode_preview_data_url(bgr: np.ndarray, max_width: int = 1200) -> tuple[str, float]:
    """Encode original BGR image as PNG data URL; returns (data_url, scale_factor)."""
    h, w = bgr.shape[:2]
    scale = 1.0
    if w > max_width:
        scale = max_width / w
        bgr = cv2.resize(bgr, (max_width, max(1, int(h * scale))), interpolation=cv2.INTER_AREA)
    ok, buf = cv2.imencode(".png", bgr)
    if not ok:
        return "", 1.0
    b64 = base64.b64encode(buf.tobytes()).decode("ascii")
    return f"data:image/png;base64,{b64}", scale


def suppress_colored_watermarks(bgr: np.ndarray) -> np.ndarray:
    """Wash out ONLY very faint pastel background watermarks/security tints while strictly
    preserving 100% of printed colored text (red abnormal flags, blue/teal headers, green text).

    Crisp printed colored text always has min(B, G, R) < 155, whereas pale pastel watermarks
    have high brightness (V > 195) AND high minimum channel (min_ch > 175).
    """
    hsv = cv2.cvtColor(bgr, cv2.COLOR_BGR2HSV)
    s = hsv[:, :, 1]
    v = hsv[:, :, 2]
    min_ch = np.min(bgr, axis=2)

    # Only erase faint pale pastel tints; NEVER touch dark or vivid printed red/blue/green text
    faint_pastel_watermark = (s > 25) & (v > 195) & (min_ch > 175)
    cleaned = bgr.copy()
    cleaned[faint_pastel_watermark] = (255, 255, 255)
    return cleaned


def _to_gray(img: np.ndarray) -> np.ndarray:
    return cv2.cvtColor(img, cv2.COLOR_BGR2GRAY) if img.ndim == 3 else img


def _to_ink_gray(img: np.ndarray) -> np.ndarray:
    """Chrominance-preserving grayscale so red, blue, and green printed text stay crisp & dark.

    Standard BGR2GRAY turns bright red/green/cyan text into pale gray. Blending min(B,G,R)
    keeps white paper bright (~255) while making every printed ink color dark and razor-sharp.
    """
    if img.ndim != 3:
        return img
    lum = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY).astype(np.float32)
    min_ch = np.min(img, axis=2).astype(np.float32)
    blended = 0.80 * min_ch + 0.20 * lum
    return np.clip(blended, 0, 255).astype(np.uint8)


def _detect_tile_defects(lum_gray: np.ndarray, ink_gray: np.ndarray) -> list[dict[str, Any]]:
    """Scan a 6x4 tile grid on the original page to catch localized blur, dark shadows,
    flash glare, or faded/washed-out ink."""
    h, w = lum_gray.shape[:2]
    global_paper = float(np.percentile(lum_gray, 90))
    defects: list[dict[str, Any]] = []

    tile_h = h / TILE_ROWS
    tile_w = w / TILE_COLS
    norm_scale = min(1.0, 1000.0 / float(max(w, 1)))

    for r in range(TILE_ROWS):
        for c in range(TILE_COLS):
            y0, y1 = int(r * tile_h), int((r + 1) * tile_h)
            x0, x1 = int(c * tile_w), int((c + 1) * tile_w)
            lum_patch = lum_gray[y0:y1, x0:x1]
            ink_patch = ink_gray[y0:y1, x0:x1]
            if lum_patch.size == 0:
                continue

            p90 = float(np.percentile(lum_patch, 90))
            p10 = float(np.percentile(lum_patch, 10))
            spread = p90 - p10
            ink_p90 = float(np.percentile(ink_patch, 90))
            if norm_scale < 0.99:
                ph, pw = ink_patch.shape[:2]
                lap_patch = cv2.resize(
                    ink_patch,
                    (max(16, int(pw * norm_scale)), max(16, int(ph * norm_scale))),
                    interpolation=cv2.INTER_AREA,
                )
            else:
                lap_patch = ink_patch
            lap = float(cv2.Laplacian(lap_patch, cv2.CV_64F).var())
            blown_ratio = float(np.mean(lum_patch >= 253))

            # 1. Localized shadow / dark patch (significantly darker than surrounding paper)
            if p90 < TILE_SHADOW_BRIGHTNESS and global_paper - p90 > 42:
                defects.append({
                    "reason": "localized_shadow",
                    "bbox": [float(x0), float(y0), float(x1), float(y1)],
                    "score": round(p90, 1),
                })
                continue

            # 2. Flash glare (blown-out white region when surrounding paper is dimmer)
            if blown_ratio >= TILE_GLARE_RATIO and global_paper < 245 and spread < 22:
                defects.append({
                    "reason": "flash_glare",
                    "bbox": [float(x0), float(y0), float(x1), float(y1)],
                    "score": round(blown_ratio, 2),
                })
                continue

            # Check whether this tile actually contains text ink (not blank paper with a crease)
            local_bg = cv2.GaussianBlur(ink_patch, (0, 0), sigmaX=15)
            ink_diff = local_bg.astype(np.int16) - ink_patch.astype(np.int16)
            has_ink = float(np.percentile(ink_diff, 99)) >= 14.0 and float(np.mean(ink_diff >= 10)) > 0.008
            if not has_ink:
                continue

            # 3. Localized blur on ink-bearing tile
            if lap < TILE_BLUR_MIN:
                defects.append({
                    "reason": "localized_blur",
                    "bbox": [float(x0), float(y0), float(x1), float(y1)],
                    "score": round(lap, 1),
                })
                continue

            # 4. Localized faded / washed-out text (measure ACTUAL ink stroke pixels, not fixed area percentile)
            tile_ink = ink_patch[ink_diff >= 10]
            if tile_ink.size >= 15:
                tile_ink_dark = float(np.percentile(tile_ink, 20))
                tile_ink_contrast = ink_p90 - tile_ink_dark
                if tile_ink_contrast < TILE_FADED_CONTRAST:
                    defects.append({
                        "reason": "localized_faded",
                        "bbox": [float(x0), float(y0), float(x1), float(y1)],
                        "score": round(tile_ink_contrast, 1),
                    })

    return defects


def assess_quality(bgr: np.ndarray, strict: bool = True) -> QualityReport:
    """Measure whole-page AND tile-level sharpness, brightness, exposure, and contrast."""
    lum_gray = _to_gray(bgr)
    ink_gray = _to_ink_gray(bgr)
    h, w = lum_gray.shape[:2]
    if strict and min(h, w) < MIN_SIDE:
        raise ReportError(
            "image_too_small",
            "Image resolution is too low to read reliably. Please upload a clearer photo.",
            422,
        )

    scale = 1000.0 / w
    small_lum = cv2.resize(lum_gray, (1000, max(1, int(h * scale))), interpolation=cv2.INTER_AREA)
    small_ink = cv2.resize(ink_gray, (1000, max(1, int(h * scale))), interpolation=cv2.INTER_AREA)

    sharp = float(cv2.Laplacian(small_ink, cv2.CV_64F).var())
    bright = float(np.percentile(small_lum, 90))
    paper_ink = float(np.percentile(small_ink, 90))

    # Measure ACTUAL ink stroke darkness & contrast (immune to sparse 1-test lab slips)
    small_bg = cv2.GaussianBlur(small_ink, (0, 0), sigmaX=15)
    small_diff = small_bg.astype(np.int16) - small_ink.astype(np.int16)
    ink_pixels = small_ink[small_diff >= 12]
    if ink_pixels.size >= 40:
        ink_p1 = float(np.percentile(ink_pixels, 20))
        contrast = float(paper_ink - ink_p1)
    else:
        ink_p1 = float(np.percentile(small_ink, 1))
        contrast = float(np.percentile(small_ink, 99) - ink_p1)

    tile_defects = _detect_tile_defects(lum_gray, ink_gray) if strict else []
    q = QualityReport(w, h, sharp, bright, contrast, ink_darkness_p1=ink_p1, tile_defects=tile_defects)

    if strict:
        if bright < DARK_REJECT:
            raise ReportError("image_too_dark", "Photo is too dark to read. Retake in better lighting.", 422)
        if ink_p1 > TOO_LIGHT_INK_P1_REJECT:
            raise ReportError("image_too_light", "Photo is overexposed or blank. Retake in even lighting.", 422)
        if contrast < CONTRAST_REJECT:
            raise ReportError("image_low_contrast", "Text contrast is too low to read. Please retake.", 422)
        if sharp < BLUR_REJECT:
            raise ReportError("image_too_blurry", "Photo is too blurry to read. Hold steady and retake.", 422)

    if bright < DARK_WARN:
        q.warnings.append("image_low_light")
    if ink_p1 > TOO_LIGHT_INK_P1_WARN:
        q.warnings.append("image_too_light")
    if sharp < BLUR_WARN:
        q.warnings.append("image_blurry")
    if contrast < CONTRAST_WARN:
        q.warnings.append("image_low_contrast")
    if min(h, w) < 850:
        q.warnings.append("image_low_resolution")
    if tile_defects:
        q.warnings.append("partial_unreadable_regions")
    return q
