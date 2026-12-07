"""Image decoding (JPEG/PNG/HEIF), quality gates, tile-level defect maps, watermark filtering,
perspective/deskew cleanup, and inverse coordinate projection back to original pixels."""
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
TARGET_WIDTH = 2000

# Whole-page thresholds
BLUR_REJECT = 22.0
BLUR_WARN = 180.0
DARK_REJECT = 38.0
DARK_WARN = 115.0
CONTRAST_REJECT = 22.0
CONTRAST_WARN = 55.0

# Tile-level thresholds (for localized blur, thumb shadow, flash glare)
TILE_ROWS = 6
TILE_COLS = 4
TILE_BLUR_MIN = 45.0
TILE_SHADOW_BRIGHTNESS = 85.0
TILE_GLARE_RATIO = 0.45  # >=45% blown-out pixels (253..255) surrounded by darker paper


@dataclass
class QualityReport:
    width: int
    height: int
    sharpness: float
    brightness: float
    contrast: float
    warnings: list[str] = field(default_factory=list)
    tile_defects: list[dict[str, Any]] = field(default_factory=list)

    def to_dict(self) -> dict[str, Any]:
        return {
            "width": self.width,
            "height": self.height,
            "sharpness": round(self.sharpness, 1),
            "brightness": round(self.brightness, 1),
            "contrast": round(self.contrast, 1),
            "tile_defect_count": len(self.tile_defects),
        }


@dataclass
class PreparedImage:
    original_bgr: np.ndarray
    work_gray: np.ndarray
    work_binary: np.ndarray
    # 3x3 homography mapping WORK coordinates -> ORIGINAL image coordinates
    work_to_orig: np.ndarray
    quality: QualityReport

    def project_box_to_original(self, x0: float, y0: float, x1: float, y1: float) -> list[float]:
        """Project a bounding box from preprocessed work space back onto original image pixels."""
        pts = np.array(
            [[[x0, y0]], [[x1, y0]], [[x1, y1]], [[x0, y1]]],
            dtype=np.float32,
        )
        mapped = cv2.perspectiveTransform(pts, self.work_to_orig).reshape(-1, 2)
        h, w = self.original_bgr.shape[:2]
        ox0 = float(np.clip(mapped[:, 0].min(), 0, w))
        oy0 = float(np.clip(mapped[:, 1].min(), 0, h))
        ox1 = float(np.clip(mapped[:, 0].max(), 0, w))
        oy1 = float(np.clip(mapped[:, 1].max(), 0, h))
        return [round(ox0, 1), round(oy0, 1), round(ox1, 1), round(oy1, 1)]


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
    """Wash out faint colored stamps/watermarks (pastel purple/blue/red) while preserving dark text."""
    hsv = cv2.cvtColor(bgr, cv2.COLOR_BGR2HSV)
    s = hsv[:, :, 1]
    v = hsv[:, :, 2]
    # Faint colored watermark/stamp: noticeable saturation + high brightness (not dark black ink)
    watermark_mask = (s > 35) & (v > 145)
    cleaned = bgr.copy()
    cleaned[watermark_mask] = (255, 255, 255)
    return cleaned


def _to_gray(img: np.ndarray) -> np.ndarray:
    return cv2.cvtColor(img, cv2.COLOR_BGR2GRAY) if img.ndim == 3 else img


def _detect_tile_defects(gray: np.ndarray) -> list[dict[str, Any]]:
    """Scan a 6x4 tile grid on the original page to catch localized blur, dark shadows, or flash glare."""
    h, w = gray.shape[:2]
    global_paper = float(np.percentile(gray, 90))
    defects: list[dict[str, Any]] = []

    tile_h = h / TILE_ROWS
    tile_w = w / TILE_COLS

    for r in range(TILE_ROWS):
        for c in range(TILE_COLS):
            y0, y1 = int(r * tile_h), int((r + 1) * tile_h)
            x0, x1 = int(c * tile_w), int((c + 1) * tile_w)
            patch = gray[y0:y1, x0:x1]
            if patch.size == 0:
                continue

            p90 = float(np.percentile(patch, 90))
            p10 = float(np.percentile(patch, 10))
            spread = p90 - p10
            lap = float(cv2.Laplacian(patch, cv2.CV_64F).var())
            blown_ratio = float(np.mean(patch >= 253))

            # 1. Localized heavy shadow (much darker than the rest of the paper)
            if p90 < TILE_SHADOW_BRIGHTNESS and global_paper - p90 > 55:
                defects.append({
                    "reason": "localized_shadow",
                    "bbox": [float(x0), float(y0), float(x1), float(y1)],
                    "score": round(p90, 1),
                })
                continue

            # 2. Flash glare (blown-out white region when surrounding paper is dimmer)
            if blown_ratio >= TILE_GLARE_RATIO and global_paper < 245 and spread < 20:
                defects.append({
                    "reason": "flash_glare",
                    "bbox": [float(x0), float(y0), float(x1), float(y1)],
                    "score": round(blown_ratio, 2),
                })
                continue

            # 3. Localized blur: use local background subtraction so smooth paper creases/gradients
            #    on blank paper never look like ink, while blurred text smudges still register.
            local_bg = cv2.GaussianBlur(patch, (0, 0), sigmaX=15)
            ink_diff = local_bg.astype(np.int16) - patch.astype(np.int16)
            has_ink = float(np.percentile(ink_diff, 99)) >= 14.0 and float(np.mean(ink_diff >= 10)) > 0.008
            if has_ink and lap < TILE_BLUR_MIN:
                defects.append({
                    "reason": "localized_blur",
                    "bbox": [float(x0), float(y0), float(x1), float(y1)],
                    "score": round(lap, 1),
                })

    return defects


def assess_quality(bgr: np.ndarray, strict: bool = True) -> QualityReport:
    """Measure whole-page AND tile-level sharpness, brightness, and contrast."""
    gray = _to_gray(bgr)
    h, w = gray.shape[:2]
    if strict and min(h, w) < MIN_SIDE:
        raise ReportError(
            "image_too_small",
            "Image resolution is too low to read reliably. Please upload a clearer photo.",
            422,
        )

    scale = 1000.0 / w
    small = cv2.resize(gray, (1000, max(1, int(h * scale))), interpolation=cv2.INTER_AREA)
    sharp = float(cv2.Laplacian(small, cv2.CV_64F).var())
    bright = float(np.percentile(small, 90))
    contrast = float(np.percentile(small, 99) - np.percentile(small, 1))

    tile_defects = _detect_tile_defects(gray) if strict else []
    q = QualityReport(w, h, sharp, bright, contrast, tile_defects=tile_defects)

    if strict:
        if bright < DARK_REJECT:
            raise ReportError("image_too_dark", "Photo is too dark to read. Retake in better lighting.", 422)
        if sharp < BLUR_REJECT:
            raise ReportError("image_too_blurry", "Photo is too blurry to read. Hold steady and retake.", 422)
        if contrast < CONTRAST_REJECT:
            raise ReportError("image_low_contrast", "Text contrast is too low to read. Please retake.", 422)

    if bright < DARK_WARN:
        q.warnings.append("image_low_light")
    if sharp < BLUR_WARN:
        q.warnings.append("image_blurry")
    if contrast < CONTRAST_WARN:
        q.warnings.append("image_low_contrast")
    if min(h, w) < 900:
        q.warnings.append("image_low_resolution")
    if tile_defects:
        q.warnings.append("partial_unreadable_regions")
    return q


def _order_corners(pts: np.ndarray) -> np.ndarray:
    s = pts.sum(axis=1)
    d = np.diff(pts, axis=1).ravel()
    return np.array(
        [pts[np.argmin(s)], pts[np.argmin(d)], pts[np.argmax(s)], pts[np.argmax(d)]],
        dtype=np.float32,
    )


def _flatten_page_with_matrix(bgr: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Flatten perspective if clear 4-corner page is visible; returns (warped, orig_to_flat_3x3)."""
    identity = np.eye(3, dtype=np.float32)
    h, w = bgr.shape[:2]
    scale = 800.0 / max(h, w)
    small = cv2.resize(bgr, (int(w * scale), int(h * scale)), interpolation=cv2.INTER_AREA)
    gray = cv2.GaussianBlur(_to_gray(small), (7, 7), 0)
    _, mask = cv2.threshold(gray, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((25, 25), np.uint8))
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if not contours:
        return bgr, identity

    biggest = max(contours, key=cv2.contourArea)
    area_ratio = cv2.contourArea(biggest) / float(small.shape[0] * small.shape[1])
    if not (0.35 <= area_ratio <= 0.96):
        return bgr, identity

    peri = cv2.arcLength(biggest, True)
    approx = cv2.approxPolyDP(biggest, 0.02 * peri, True)
    if len(approx) != 4 or not cv2.isContourConvex(approx):
        return bgr, identity

    corners = _order_corners(approx.reshape(4, 2).astype(np.float32)) / scale
    tl, tr, br, bl = corners
    width = int(max(np.linalg.norm(br - bl), np.linalg.norm(tr - tl)))
    height = int(max(np.linalg.norm(tr - br), np.linalg.norm(tl - bl)))
    if width < MIN_SIDE or height < MIN_SIDE:
        return bgr, identity

    dst = np.array([[0, 0], [width - 1, 0], [width - 1, height - 1], [0, height - 1]], dtype=np.float32)
    m = cv2.getPerspectiveTransform(corners, dst)
    warped = cv2.warpPerspective(bgr, m, (width, height), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
    return warped, m.astype(np.float32)


def _estimate_skew(gray: np.ndarray, max_angle: float = 12.0) -> float:
    h, w = gray.shape[:2]
    scale = 600.0 / w
    small = cv2.resize(gray, (600, max(1, int(h * scale))), interpolation=cv2.INTER_AREA)
    _, ink = cv2.threshold(small, 0, 255, cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU)

    def _rot_score(angle: float) -> float:
        sh, sw = ink.shape[:2]
        m = cv2.getRotationMatrix2D((sw / 2, sh / 2), angle, 1.0)
        rot = cv2.warpAffine(ink, m, (sw, sh), flags=cv2.INTER_NEAREST, borderValue=0)
        rows = rot.sum(axis=1).astype(np.float64)
        return float(np.sum(np.diff(rows) ** 2))

    coarse = max(np.arange(-max_angle, max_angle + 0.01, 1.0), key=_rot_score)
    fine = max(np.arange(coarse - 1.0, coarse + 1.01, 0.25), key=_rot_score)
    return float(fine)


def _even_lighting(gray: np.ndarray) -> np.ndarray:
    h, w = gray.shape[:2]
    k = max(15, (min(h, w) // 30) | 1)
    bg = cv2.medianBlur(cv2.dilate(gray, np.ones((7, 7), np.uint8)), k)
    flat = cv2.divide(gray, bg, scale=255)
    return cv2.normalize(flat, None, 0, 255, cv2.NORM_MINMAX)


def prepare_image(bgr: np.ndarray, strict_quality: bool = True) -> PreparedImage:
    """Clean image for OCR while keeping the exact inverse matrix back to original pixels."""
    quality = assess_quality(bgr, strict=strict_quality)

    # 1. Suppress faint colored stamps/watermarks before geometry & grayscale
    cleaned = suppress_colored_watermarks(bgr)

    # 2. Perspective flatten
    flat, m_flat = _flatten_page_with_matrix(cleaned)

    # 3. Resize to TARGET_WIDTH
    fh, fw = flat.shape[:2]
    scale = TARGET_WIDTH / float(fw)
    resized = cv2.resize(
        _to_gray(flat),
        (TARGET_WIDTH, max(1, int(fh * scale))),
        interpolation=cv2.INTER_AREA if scale < 1 else cv2.INTER_CUBIC,
    )
    m_scale = np.array([[scale, 0, 0], [0, scale, 0], [0, 0, 1]], dtype=np.float32)

    # 4. Even lighting & deskew
    gray = _even_lighting(resized)
    angle = _estimate_skew(gray)
    m_rot3 = np.eye(3, dtype=np.float32)
    if abs(angle) >= 0.4:
        gh, gw = gray.shape[:2]
        m2 = cv2.getRotationMatrix2D((gw / 2, gh / 2), angle, 1.0)
        gray = cv2.warpAffine(gray, m2, (gw, gh), flags=cv2.INTER_CUBIC, borderValue=255)
        m_rot3[:2, :] = m2.astype(np.float32)

    if "image_low_light" in quality.warnings or "image_blurry" in quality.warnings:
        gray = cv2.fastNlMeansDenoising(gray, None, h=9, templateWindowSize=7, searchWindowSize=21)

    _, binary = cv2.threshold(gray, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)

    # Total forward matrix: orig -> flat -> resized -> rotated
    orig_to_work = m_rot3 @ m_scale @ m_flat
    work_to_orig = np.linalg.inv(orig_to_work).astype(np.float32)

    return PreparedImage(
        original_bgr=bgr,
        work_gray=gray,
        work_binary=binary,
        work_to_orig=work_to_orig,
        quality=quality,
    )
