"""Local OCR engine powered exclusively by LiteParse + OCRia-nano-1 + LayoutNet,
with highest-accuracy box deduplication, leftover-ink detection, and targeted re-OCR recovery."""
from __future__ import annotations

from dataclasses import dataclass
from typing import Any

import cv2
import numpy as np

from app.errors import ReportError

try:
    from liteparse import LiteParse, models as liteparse_models

    LITEPARSE_AVAILABLE = True
except ImportError:
    LITEPARSE_AVAILABLE = False

_ocria_blocks_instance: Any = None


@dataclass
class OCRToken:
    text: str
    x0: float
    y0: float
    x1: float
    y1: float
    conf: float  # 0.0 .. 1.0


def deduplicate_overlapping_tokens(tokens: list[OCRToken], overlap_thresh: float = 0.30) -> list[OCRToken]:
    """Ensure only ONE token box occupies a text area, prioritizing highest accuracy (confidence)."""
    if len(tokens) <= 1:
        return list(tokens)

    def _area(t: OCRToken) -> float:
        return max(1.0, (t.x1 - t.x0) * (t.y1 - t.y0))

    ranked = sorted(tokens, key=lambda t: (-t.conf, -_area(t)))
    kept: list[OCRToken] = []
    for cand in ranked:
        c_area = _area(cand)
        overlaps = False
        for prev in kept:
            ix0 = max(cand.x0, prev.x0)
            iy0 = max(cand.y0, prev.y0)
            ix1 = min(cand.x1, prev.x1)
            iy1 = min(cand.y1, prev.y1)
            if ix1 > ix0 and iy1 > iy0:
                inter = (ix1 - ix0) * (iy1 - iy0)
                if inter / min(c_area, _area(prev)) >= overlap_thresh:
                    overlaps = True
                    break
        if not overlaps:
            kept.append(cand)

    kept.sort(key=lambda t: (round(t.y0 / 12.0), t.x0))
    return kept


def _init_ocria_nano_blocks() -> Any:
    """Initialize LiteParse with OCRia-nano-1 + LayoutNet block/table extraction."""
    if not LITEPARSE_AVAILABLE:
        raise ReportError(
            "ocr_unavailable",
            "LiteParse is not installed. Run: pip install liteparse",
            503,
        )
    try:
        installed = [m.name for m in liteparse_models.list()]
        if "ocria-nano" not in installed:
            liteparse_models.pull("ocria-nano", quiet=True)
    except Exception as exc:
        raise ReportError(
            "ocria_models_missing",
            "OCRia-nano-1 weights are not downloaded yet. Restart via start.sh or run: lit models pull ocria-nano",
            503,
        ) from exc
    return LiteParse(
        ocr_backend="ocria-nano",
        ocr_enabled=True,
        keep_headers_footers=True,
        extract_blocks=True,
        quiet=True,
    )


def warm_up_ocr() -> str:
    """Pre-load LiteParse + OCRia-nano-1 once at server startup."""
    global _ocria_blocks_instance
    if _ocria_blocks_instance is None:
        _ocria_blocks_instance = _init_ocria_nano_blocks()
    return "ocria-nano-1"


def _build_structured_rows(
    page: Any,
    tokens: list[OCRToken],
    raw_items: list[Any],
    page_w: int,
    sx: float,
    sy: float,
) -> list[str]:
    """Merge LayoutNet table blocks with ALL non-table text_items in exact top-to-bottom Y order.
    Guarantees headers, patient metadata, lab details, and footers are never dropped."""
    from app.pipeline.rows import build_rows

    y_entries: list[tuple[float, str]] = []
    table_item_indices: set[int] = set()
    table_boxes_px: list[tuple[float, float, float, float]] = []

    blocks = getattr(page, "blocks", None) or []
    for blk in blocks:
        if getattr(blk, "kind", "") != "table":
            continue
        blk_rows: list[str] = []
        header = getattr(blk, "header", None) or []
        if header:
            h_cells = [str(getattr(c, "text", c) or "").strip() for c in header]
            if any(h_cells):
                blk_rows.append(" | ".join(c for c in h_cells if c))
        for t_row in getattr(blk, "rows", None) or []:
            cells = [str(getattr(c, "text", c) or "").strip() for c in t_row]
            if any(cells):
                blk_rows.append(" | ".join(c for c in cells if c))
        if not blk_rows:
            continue

        indices = getattr(blk, "text_item_indices", None) or []
        table_item_indices.update(indices)

        bbox = getattr(blk, "bbox", None)
        if bbox is not None:
            if isinstance(bbox, (tuple, list)) and len(bbox) == 4:
                bx0, by0, bx1, by1 = float(bbox[0]) * sx, float(bbox[1]) * sy, float(bbox[2]) * sx, float(bbox[3]) * sy
            else:
                bx0 = float(bbox.x) * sx
                by0 = float(bbox.y) * sy
                bx1 = float(bbox.x + bbox.width) * sx
                by1 = float(bbox.y + bbox.height) * sy
            table_boxes_px.append((bx0, by0, bx1, by1))
            base_y = by0
        elif indices:
            ys = [float(raw_items[i].y) * sy for i in indices if 0 <= i < len(raw_items)]
            base_y = min(ys) if ys else 500.0
        else:
            base_y = 500.0

        for offset, row_txt in enumerate(blk_rows):
            y_entries.append((base_y + offset * 0.01, row_txt))

    def _in_table_box(t: OCRToken) -> bool:
        cx = (t.x0 + t.x1) / 2.0
        cy = (t.y0 + t.y1) / 2.0
        for bx0, by0, bx1, by1 in table_boxes_px:
            if bx0 - 4 <= cx <= bx1 + 4 and by0 - 4 <= cy <= by1 + 4:
                return True
        return False

    non_table_tokens: list[OCRToken] = []
    if table_boxes_px:
        for tok in tokens:
            if not _in_table_box(tok):
                non_table_tokens.append(tok)
    elif table_item_indices:
        covered_texts = {
            str(raw_items[i].text).strip().lower()
            for i in table_item_indices
            if 0 <= i < len(raw_items)
        }
        for tok in tokens:
            if tok.text.strip().lower() not in covered_texts:
                non_table_tokens.append(tok)
    else:
        non_table_tokens = list(tokens)

    if non_table_tokens:
        reconstructed = build_rows(non_table_tokens, page=1, page_width=page_w, is_digital=False)
        for r in reconstructed:
            row_y = min(t.y0 for t in r.tokens) if r.tokens else 0.0
            y_entries.append((row_y, r.text))

    y_entries.sort(key=lambda pair: pair[0])
    rows = [txt for _, txt in y_entries if txt.strip()]
    if not rows:
        fallback = str(getattr(page, "text", "") or "").strip()
        rows = [ln.strip() for ln in fallback.splitlines() if ln.strip()]
    return rows


def run_liteparse_structured(
    raw_bytes: bytes,
    page_pixel_sizes: list[tuple[int, int]] | None = None,
) -> list[tuple[list[OCRToken], list[str]]]:
    """Run LiteParse + OCRia-nano-1 + LayoutNet on raw PDF or PNG bytes.
    Returns per-page (deduplicated_pixel_tokens, complete_y_ordered_rows)."""
    global _ocria_blocks_instance
    if _ocria_blocks_instance is None:
        _ocria_blocks_instance = _init_ocria_nano_blocks()

    try:
        parsed = _ocria_blocks_instance.parse(raw_bytes)
    except Exception as exc:
        raise ReportError("ocr_failed", f"LiteParse (OCRia-nano-1) failed to parse document: {exc}", 500) from exc

    out: list[tuple[list[OCRToken], list[str]]] = []
    for idx, page in enumerate(parsed.pages or []):
        if page_pixel_sizes and idx < len(page_pixel_sizes):
            target_w, target_h = page_pixel_sizes[idx]
        else:
            target_w, target_h = int(round(page.width)), int(round(page.height))

        sx = float(target_w) / max(float(page.width), 1.0)
        sy = float(target_h) / max(float(page.height), 1.0)

        raw_items = getattr(page, "text_items", None) or []
        raw_tokens: list[OCRToken] = []
        for item in raw_items:
            clean = str(item.text).strip()
            if not clean:
                continue
            x0 = round(max(0.0, float(item.x) * sx), 1)
            y0 = round(max(0.0, float(item.y) * sy), 1)
            x1 = round(min(float(target_w), float(item.x + item.width) * sx), 1)
            y1 = round(min(float(target_h), float(item.y + item.height) * sy), 1)
            conf = float(item.confidence) if item.confidence is not None else 1.0
            raw_tokens.append(OCRToken(clean, x0, y0, x1, y1, round(conf, 3)))

        tokens = deduplicate_overlapping_tokens(raw_tokens)
        rows = _build_structured_rows(page, tokens, raw_items, target_w, sx, sy)
        out.append((tokens, rows))
    return out


def detect_leftover_ink(work_binary: np.ndarray, tokens: list[OCRToken]) -> list[dict[str, Any]]:
    """Mask out all recognized OCR boxes and detect unread horizontal ink clusters (silent omissions)."""
    h, w = work_binary.shape[:2]
    ink = (255 - work_binary).copy()

    h_kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (max(40, w // 12), 1))
    v_kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (1, max(40, h // 12)))
    ink = cv2.subtract(ink, cv2.morphologyEx(ink, cv2.MORPH_OPEN, h_kernel))
    ink = cv2.subtract(ink, cv2.morphologyEx(ink, cv2.MORPH_OPEN, v_kernel))

    for tok in tokens:
        x0 = max(0, int(tok.x0) - 6)
        y0 = max(0, int(tok.y0) - 3)
        x1 = min(w, int(tok.x1) + 6)
        y1 = min(h, int(tok.y1) + 3)
        ink[y0:y1, x0:x1] = 0

    ink[int(h * 0.90) :, int(w * 0.68) :] = 0
    ink[: int(h * 0.015), :] = 0
    ink[int(h * 0.985) :, :] = 0
    ink[:, : int(w * 0.015)] = 0
    ink[:, int(w * 0.985) :] = 0

    cluster_kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (22, 3))
    clusters = cv2.dilate(ink, cluster_kernel, iterations=1)
    contours, _ = cv2.findContours(clusters, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)

    regions: list[dict[str, Any]] = []
    for cnt in contours:
        x, y, cw, ch = cv2.boundingRect(cnt)
        aspect = cw / max(float(ch), 1.0)
        if cw < 45 or ch < 10 or ch > int(h * 0.22) or aspect < 1.4:
            continue
        fill = float(np.mean(ink[y : y + ch, x : x + cw] > 0))
        if fill < 0.05 or fill > 0.60:
            continue
        area = float(cw * ch)
        overlap = 0.0
        for tok in tokens:
            ix0 = max(float(x), tok.x0)
            iy0 = max(float(y), tok.y0)
            ix1 = min(float(x + cw), tok.x1)
            iy1 = min(float(y + ch), tok.y1)
            if ix1 > ix0 and iy1 > iy0:
                overlap += (ix1 - ix0) * (iy1 - iy0)
        if overlap / area > 0.28:
            continue
        regions.append({
            "reason": "unrecognized_text_region",
            "bbox": [float(x), float(y), float(x + cw), float(y + ch)],
            "score": round(fill, 3),
        })
    return regions


def recover_missed_region(work_gray: np.ndarray, bbox: list[float]) -> list[OCRToken]:
    """Crop a missed ink region, boost local contrast (CLAHE + unsharp + 1.5x upscale),
    and run a targeted second-pass OCRia-nano-1 read to recover faint/slightly blurry lines."""
    h, w = work_gray.shape[:2]
    pad_x, pad_y = 14, 10
    x0 = max(0, int(bbox[0]) - pad_x)
    y0 = max(0, int(bbox[1]) - pad_y)
    x1 = min(w, int(bbox[2]) + pad_x)
    y1 = min(h, int(bbox[3]) + pad_y)
    crop = work_gray[y0:y1, x0:x1]
    if crop.size == 0 or crop.shape[0] < 8 or crop.shape[1] < 20:
        return []

    scale = 1.5
    up = cv2.resize(crop, (max(1, int(crop.shape[1] * scale)), max(1, int(crop.shape[0] * scale))), interpolation=cv2.INTER_CUBIC)
    clahe = cv2.createCLAHE(clipLimit=2.4, tileGridSize=(8, 8))
    enh = clahe.apply(up)
    blur = cv2.GaussianBlur(enh, (0, 0), 1.2)
    sharp = cv2.addWeighted(enh, 1.45, blur, -0.45, 0)

    recovered: list[OCRToken] = []
    try:
        ok, png_buf = cv2.imencode(".png", cv2.cvtColor(sharp, cv2.COLOR_GRAY2BGR))
        if not ok:
            return []
        sh, sw = sharp.shape[:2]
        lp_pages = run_liteparse_structured(png_buf.tobytes(), [(sw, sh)])
        raw_toks = lp_pages[0][0] if lp_pages else []
    except Exception:
        return []

    for tok in raw_toks:
        if tok.conf < 0.65 or not any(ch.isalnum() for ch in tok.text):
            continue
        recovered.append(
            OCRToken(
                text=tok.text,
                x0=round(x0 + tok.x0 / scale, 1),
                y0=round(y0 + tok.y0 / scale, 1),
                x1=round(x0 + tok.x1 / scale, 1),
                y1=round(y0 + tok.y1 / scale, 1),
                conf=tok.conf,
            )
        )
    return recovered
