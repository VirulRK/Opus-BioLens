"""Magic-byte file detection, shared PDF unlock/validation, native digital PDF extraction
(PyMuPDF) with universal unexplained-ink header/footer recovery, and Azure AI Document
Intelligence (prebuilt-layout) photo/scanned-PDF ingestion."""
from __future__ import annotations

from dataclasses import dataclass, field
from typing import Any

import cv2
import numpy as np
import pymupdf

from app.config import settings
from app.errors import ReportError
from app.pipeline.azure_doc_intel import run_azure_doc_intel_on_bgr
from app.pipeline.ocr import (
    OCRToken,
    box_area,
    box_intersection_area,
    deduplicate_overlapping_tokens,
)
from app.pipeline.preprocess import (
    _to_ink_gray,
    assess_quality,
    decode_image,
    encode_preview_data_url,
    suppress_colored_watermarks,
)

PNG_SIG = b"\x89PNG\r\n\x1a\n"
JPEG_SIG = b"\xff\xd8\xff"
HEIF_BRANDS = {b"heic", b"heix", b"hevc", b"hevx", b"mif1", b"msf1", b"heim", b"heis"}
MIN_DIGITAL_CHARS = 30
_GRAPHIC_OCR_ZOOM = 3.5
_GRAPHIC_PAD_PX = 16

_UNRECONCILABLE_PHOTO_WARNINGS = {
    "image_blurry",
    "image_low_light",
    "image_too_light",
    "image_low_contrast",
    "image_low_resolution",
}


@dataclass
class IngestedPage:
    page_number: int
    method: str  # "digital_pdf" | "ocr"
    width: int
    height: int
    tokens: list[OCRToken]  # Original image coordinates (for exact UI overlays)
    layout_rows: list[str] = field(default_factory=list)
    problem_regions: list[dict[str, Any]] = field(default_factory=list)
    quality: dict[str, Any] = field(default_factory=dict)
    warnings: list[str] = field(default_factory=list)
    preview_data_url: str | None = None
    ocr_engine: str = "azure-doc-intel"


def detect_file_type(data: bytes) -> str:
    """Inspect magic bytes to classify PDF, JPEG, PNG, WebP, HEIF/HEIC, BMP, or TIFF."""
    if not data:
        return "unknown"
    if data[:5] == b"%PDF-":
        return "pdf"
    if data[:8] == PNG_SIG:
        return "png"
    if data[:3] == JPEG_SIG:
        return "jpeg"
    if len(data) >= 12 and data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "webp"
    if data[:2] == b"BM":
        return "bmp"
    if data[:4] in (b"II*\x00", b"MM\x00*"):
        return "tiff"
    if len(data) >= 12 and data[4:8] == b"ftyp":
        major = data[8:12]
        header_window = data[8 : min(len(data), 48)]
        if major in HEIF_BRANDS or any(b in header_window for b in HEIF_BRANDS):
            return "heif"
    return "unknown"


def validate_upload_bytes(data: bytes) -> str:
    """Validate upload byte size and magic-byte file signature; returns detected file_type."""
    if len(data) > settings.max_file_bytes:
        raise ReportError("file_too_large", "Uploaded file exceeds the 10 MB limit.", 413)
    file_type = detect_file_type(data)
    if file_type == "unknown":
        raise ReportError(
            "unsupported_file_type",
            "Only PDF, JPEG, PNG, WebP, HEIF/HEIC, BMP, and TIFF files are supported.",
            415,
        )
    return file_type


def open_validated_pdf(data: bytes, pdf_password: str | None = None) -> pymupdf.Document:
    """Open a PDF stream, unlock with password if required, and enforce page limits."""
    try:
        doc = pymupdf.open(stream=data, filetype="pdf")
    except Exception as exc:
        raise ReportError("invalid_pdf", "Could not open the uploaded PDF file.", 422) from exc

    try:
        if doc.needs_pass:
            if not pdf_password:
                raise ReportError(
                    "pdf_password_required",
                    "This PDF is password-protected. Please enter the password to unlock it.",
                    401,
                )
            if not doc.authenticate(pdf_password):
                raise ReportError(
                    "pdf_invalid_password",
                    "The PDF password provided is incorrect.",
                    401,
                )
        if len(doc) == 0:
            raise ReportError("empty_pdf", "The uploaded PDF has no pages.", 422)
        if len(doc) > settings.max_pdf_pages:
            raise ReportError(
                "too_many_pages",
                f"PDF exceeds the {settings.max_pdf_pages}-page limit.",
                422,
            )
    except Exception:
        doc.close()
        raise
    return doc


def render_document_previews(data: bytes, pdf_password: str | None = None) -> tuple[str, list[dict[str, Any]]]:
    """Shared preview renderer for `/reports/preview` and lazy `/reports/{id}/snapshot` hydration."""
    file_type = validate_upload_bytes(data)
    pages_out: list[dict[str, Any]] = []
    if file_type == "pdf":
        doc = open_validated_pdf(data, pdf_password)
        try:
            for idx, page in enumerate(doc, start=1):
                pix = page.get_pixmap(dpi=150, alpha=False)
                bgr = _pixmap_to_bgr(pix)
                preview_url, _ = encode_preview_data_url(bgr)
                pages_out.append({
                    "page": idx,
                    "width": pix.width,
                    "height": pix.height,
                    "preview_data_url": preview_url,
                })
        finally:
            doc.close()
    else:
        bgr = decode_image(data)
        h, w = bgr.shape[:2]
        preview_url, _ = encode_preview_data_url(bgr)
        pages_out.append({
            "page": 1,
            "width": w,
            "height": h,
            "preview_data_url": preview_url,
        })
    return file_type, pages_out


def _pixmap_to_bgr(pix: pymupdf.Pixmap) -> np.ndarray:
    arr = np.frombuffer(pix.samples, dtype=np.uint8).reshape(pix.height, pix.width, pix.n)
    if pix.n == 4:
        return cv2.cvtColor(arr, cv2.COLOR_RGBA2BGR)
    if pix.n == 3:
        return cv2.cvtColor(arr, cv2.COLOR_RGB2BGR)
    return cv2.cvtColor(arr, cv2.COLOR_GRAY2BGR)


def _has_dominant_scan_image(pdf_page: pymupdf.Page) -> bool:
    """Detect hybrid PDFs where a scanned report image fills >= 55% of the page while
    only a tiny digital header/footer text layer exists."""
    page_area = max(1.0, float(pdf_page.rect.width * pdf_page.rect.height))
    try:
        img_infos = pdf_page.get_image_info(xrefs=True)
    except Exception:
        return False
    for info in img_infos:
        bbox = info.get("bbox")
        if not bbox or len(bbox) != 4:
            continue
        iw = max(0.0, float(bbox[2] - bbox[0]))
        ih = max(0.0, float(bbox[3] - bbox[1]))
        if (iw * ih) / page_area >= 0.55:
            return True
    return False


def _merge_boxes(boxes: list[tuple[int, int, int, int]]) -> list[tuple[int, int, int, int]]:
    """Merge overlapping or vertically adjacent crop rectangles so no band is OCR'd twice."""
    if not boxes:
        return []
    merged: list[tuple[int, int, int, int]] = []
    for box in sorted(boxes, key=lambda b: (b[1], b[0])):
        x0, y0, x1, y1 = box
        placed = False
        for i, (mx0, my0, mx1, my1) in enumerate(merged):
            if min(x1, mx1) > max(x0, mx0) - 12 and min(y1, my1) > max(y0, my0) - 16:
                merged[i] = (min(x0, mx0), min(y0, my0), max(x1, mx1), max(y1, my1))
                placed = True
                break
        if not placed:
            merged.append(box)
    return merged


def _find_unexplained_ink_bands(
    ink_full: np.ndarray,
    dig_tokens: list[OCRToken],
    y_start: int,
    y_end: int,
    min_width_px: int,
) -> list[tuple[int, int, int, int]]:
    """Universal graphic-text detector: whites out all native PDF words and thin divider lines,
    then locates remaining printed ink clusters (raster banners, corner wordmarks, or vector-outlined
    headings) even when native text like 'Page 1 of 2' appears above or beside the logo."""
    h, w = ink_full.shape[:2]
    y_start = max(0, min(h, y_start))
    y_end = max(y_start, min(h, y_end))
    if y_end - y_start < 18:
        return []

    band_ink = (ink_full[y_start:y_end, 0:w] < 185).astype(np.uint8) * 255
    for t in dig_tokens:
        if t.y1 < y_start - 4 or t.y0 > y_end + 4:
            continue
        tx0 = max(0, int(t.x0) - 5)
        ty0 = max(0, int(t.y0) - y_start - 5)
        tx1 = min(w, int(t.x1) + 5)
        ty1 = min(y_end - y_start, int(t.y1) - y_start + 5)
        if tx1 > tx0 and ty1 > ty0:
            band_ink[ty0:ty1, tx0:tx1] = 0

    # Remove thin horizontal/vertical table rules so plain divider lines never trigger Azure OCR
    horiz = cv2.morphologyEx(band_ink, cv2.MORPH_OPEN, np.ones((1, max(45, w // 12)), np.uint8))
    vert = cv2.morphologyEx(band_ink, cv2.MORPH_OPEN, np.ones((max(36, (y_end - y_start) // 3), 1), np.uint8))
    clean = cv2.subtract(cv2.subtract(band_ink, horiz), vert)
    if int(np.count_nonzero(clean)) < 75:
        return []

    grouped = cv2.dilate(clean, np.ones((16, 48), np.uint8))
    contours, _ = cv2.findContours(grouped, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    out: list[tuple[int, int, int, int]] = []
    for cnt in contours:
        cx, cy, cw, ch = cv2.boundingRect(cnt)
        if cw < min_width_px or ch < 16:
            continue
        ink_px = int(np.count_nonzero(clean[cy : cy + ch, cx : cx + cw]))
        if ink_px < 65:
            continue
        bx0 = max(0, cx - 8)
        by0 = max(0, y_start + cy - 6)
        bx1 = min(w, cx + cw + 8)
        by1 = min(h, y_start + cy + ch + 6)
        out.append((bx0, by0, bx1, by1))
    return out


def _recover_digital_pdf_graphic_text(
    pdf_page: pymupdf.Page,
    bgr_no_annots: np.ndarray,
    dig_tokens: list[OCRToken],
    zoom: float,
) -> tuple[list[OCRToken], list[str]]:
    """Universally recover printed text inside embedded raster images, corner wordmarks, or
    vector-outlined headings/footers on digital PDFs via 3.5x high-DPI crop rendering + Azure
    Document Intelligence (with annots=False and isHandwritten stripping; no crop caching)."""
    if not settings.azure_doc_intel_configured:
        return [], []

    h, w = bgr_no_annots.shape[:2]
    if h < 80 or w < 80:
        return [], []

    ink_full = _to_ink_gray(suppress_colored_watermarks(bgr_no_annots))
    candidates: list[tuple[int, int, int, int]] = []

    # 1. Universal top header scan (top 28% of page, or down to first native line if lower):
    # catches full-width banners, narrow (>=8% width) corner wordmarks, and vector-outlined titles
    # even when native text like "Page 1 of 2" sits above the logo.
    first_native_y = int(min((t.y0 for t in dig_tokens), default=0))
    header_end = min(h, max(int(h * 0.28), first_native_y + 8))
    header_bands = _find_unexplained_ink_bands(
        ink_full, dig_tokens, y_start=0, y_end=header_end, min_width_px=max(80, int(w * 0.08))
    )
    if header_bands:
        # Merge top header clusters into a single full-width band so multi-part logos use 1 Azure call
        hy0 = min(b[1] for b in header_bands)
        hy1 = max(b[3] for b in header_bands)
        candidates.append((0, hy0, w, hy1))

    # 2. Universal bottom footer scan (bottom 20% of page, >=28% width so small corner wet-signature stamps skip)
    footer_bands = _find_unexplained_ink_bands(
        ink_full, dig_tokens, y_start=int(h * 0.80), y_end=h, min_width_px=max(160, int(w * 0.28))
    )
    if footer_bands:
        fy0 = min(b[1] for b in footer_bands)
        fy1 = max(b[3] for b in footer_bands)
        candidates.append((0, fy0, w, fy1))

    # 3. Any remaining wide embedded raster image banner anywhere on the page with real uncovered ink
    page_w_pt = max(1.0, float(pdf_page.rect.width))
    try:
        img_infos = pdf_page.get_image_info(xrefs=True)
    except Exception:
        img_infos = []

    for info in img_infos:
        bbox = info.get("bbox")
        if not bbox or len(bbox) != 4:
            continue
        iw_pt = max(0.0, float(bbox[2] - bbox[0]))
        ih_pt = max(0.0, float(bbox[3] - bbox[1]))
        if iw_pt < page_w_pt * 0.30 or ih_pt < 14.0:
            continue
        ix0 = max(0, int(float(bbox[0]) * zoom))
        iy0 = max(0, int(float(bbox[1]) * zoom))
        ix1 = min(w, int(float(bbox[2]) * zoom))
        iy1 = min(h, int(float(bbox[3]) * zoom))
        if ix1 - ix0 < 120 or iy1 - iy0 < 22:
            continue
        if float(np.mean(ink_full[iy0:iy1, ix0:ix1] < 185)) < 0.0035:
            continue
        img_box = (float(ix0), float(iy0), float(ix1), float(iy1))
        covered = sum(box_intersection_area(img_box, t.bbox) for t in dig_tokens)
        if covered / box_area(img_box) < 0.25:
            candidates.append((ix0, iy0, ix1, iy1))

    regions = _merge_boxes(candidates)
    if not regions:
        return [], []

    crop_zoom = max(zoom, _GRAPHIC_OCR_ZOOM)
    crop_scale = crop_zoom / zoom
    crop_mat = pymupdf.Matrix(crop_zoom, crop_zoom)
    pad = _GRAPHIC_PAD_PX

    recovered: list[OCRToken] = []
    warnings: list[str] = []
    for rx0, ry0, rx1, ry1 in regions:
        if ry1 - ry0 < 20 or rx1 - rx0 < 60:
            continue
        clip_pt = pymupdf.Rect(rx0 / zoom, ry0 / zoom, rx1 / zoom, ry1 / zoom) & pdf_page.rect
        if clip_pt.is_empty or clip_pt.width < 20 or clip_pt.height < 8:
            continue
        pix_hi = pdf_page.get_pixmap(matrix=crop_mat, clip=clip_pt, alpha=False, annots=False)
        hi_bgr = _pixmap_to_bgr(pix_hi)
        padded_bgr = cv2.copyMakeBorder(
            hi_bgr, pad, pad, pad, pad, cv2.BORDER_CONSTANT, value=(255, 255, 255)
        )
        try:
            raw_toks, _rows, _hw = run_azure_doc_intel_on_bgr(padded_bgr)
        except Exception as exc:
            err_code = getattr(exc, "code", "letterhead_ocr_error")
            warn_tag = f"letterhead_ocr_failed:{err_code}"
            if warn_tag not in warnings:
                warnings.append(warn_tag)
            continue

        is_rescaled = raw_toks and max(t.x1 for t in raw_toks) > (rx1 - rx0) * 1.05
        inv_scale = (1.0 / crop_scale) if is_rescaled else 1.0
        eff_pad = float(pad) if is_rescaled else 0.0

        for tok in raw_toks:
            txt = tok.text.strip()
            if not txt or not any(c.isalnum() for c in txt):
                continue
            if tok.conf < 0.70 or (len(txt) == 1 and tok.conf < 0.88):
                continue
            gx0 = round(max(0.0, rx0 + (tok.x0 - eff_pad) * inv_scale), 1)
            gy0 = round(max(0.0, ry0 + (tok.y0 - eff_pad) * inv_scale), 1)
            gx1 = round(min(float(w), rx0 + (tok.x1 - eff_pad) * inv_scale), 1)
            gy1 = round(min(float(h), ry0 + (tok.y1 - eff_pad) * inv_scale), 1)
            if gx1 <= gx0 or gy1 <= gy0:
                continue
            g_box = (gx0, gy0, gx1, gy1)
            g_area = box_area(g_box)
            overlaps_native = any(
                box_intersection_area(g_box, nt.bbox) / g_area > 0.25 for nt in dig_tokens
            )
            if not overlaps_native:
                recovered.append(OCRToken(txt, gx0, gy0, gx1, gy1, round(tok.conf, 3)))

    return recovered, warnings


def _ingest_bgr_page(
    bgr: np.ndarray,
    page_number: int,
    strict_quality: bool,
    include_preview: bool,
) -> IngestedPage:
    """Ingest a photo or scanned PDF page strictly via local quality gate + Azure Document
    Intelligence (`prebuilt-layout`). Short-circuits before Azure when non-reconcilable quality
    defects already guarantee a retake."""
    if not settings.azure_doc_intel_configured:
        raise ReportError(
            "azure_doc_intel_not_configured",
            "Azure Document Intelligence is not configured. Set AZURE_DOC_INTEL_ENDPOINT and AZURE_DOC_INTEL_KEY.",
            503,
        )

    quality = assess_quality(bgr, strict=strict_quality)
    h, w = bgr.shape[:2]

    # Cost & latency optimization: skip paid Azure OCR when whole-page warnings or non-blur tile
    # defects (shadow, flash glare, faded ink) already guarantee quality_decision='retake_required'.
    has_hard_warning = bool(_UNRECONCILABLE_PHOTO_WARNINGS & set(quality.warnings))
    has_unreconcilable_tile = any(td["reason"] != "localized_blur" for td in quality.tile_defects)
    if has_hard_warning or has_unreconcilable_tile:
        preview_url = encode_preview_data_url(bgr)[0] if include_preview else None
        return IngestedPage(
            page_number=page_number,
            method="ocr",
            width=w,
            height=h,
            tokens=[],
            layout_rows=[],
            problem_regions=list(quality.tile_defects),
            quality=quality.to_dict(),
            warnings=list(quality.warnings),
            preview_data_url=preview_url,
            ocr_engine="azure-doc-intel",
        )

    orig_tokens, layout_rows, hw_dropped = run_azure_doc_intel_on_bgr(bgr)
    if len(orig_tokens) < 4 and not layout_rows:
        raise ReportError(
            "no_text_found",
            "No readable printed text could be extracted. Please retake a clear photo of the printed lab report.",
            422,
        )

    problem_regions: list[dict[str, Any]] = []
    for td in quality.tile_defects:
        tb = td["bbox"]
        if td["reason"] == "localized_blur":
            inside_toks = [t for t in orig_tokens if box_intersection_area(tb, t.bbox) > 0.0]
            alnum_toks = [t for t in inside_toks if any(c.isalnum() for c in t.text)] or inside_toks
            if alnum_toks:
                mean_c = sum(t.conf for t in alnum_toks) / len(alnum_toks)
                min_c = min(t.conf for t in alnum_toks)
                if mean_c >= 0.88 and min_c >= 0.78:
                    continue
        problem_regions.append(td)

    # Strict printed-text clarity gate: flag uncertain printed tokens (especially numeric lab values)
    for tok in orig_tokens:
        has_digit = any(ch.isdigit() for ch in tok.text)
        is_range_like = "-" in tok.text or "–" in tok.text
        if has_digit:
            if tok.conf < 0.65 or (tok.conf < 0.78 and not is_range_like):
                problem_regions.append({
                    "reason": "low_confidence_region",
                    "bbox": [tok.x0, tok.y0, tok.x1, tok.y1],
                    "score": round(tok.conf, 3),
                })
        elif tok.conf < 0.65 and len(tok.text) >= 3:
            problem_regions.append({
                "reason": "low_confidence_region",
                "bbox": [tok.x0, tok.y0, tok.x1, tok.y1],
                "score": round(tok.conf, 3),
            })

    warnings = [w for w in quality.warnings if w != "partial_unreadable_regions"]
    if problem_regions:
        warnings.append("partial_unreadable_regions")
    if hw_dropped > 0 and "handwritten_notes_ignored" not in warnings:
        warnings.append("handwritten_notes_ignored")

    preview_url = encode_preview_data_url(bgr)[0] if include_preview else None
    q_dict = quality.to_dict()
    q_dict["handwritten_words_dropped"] = hw_dropped
    return IngestedPage(
        page_number=page_number,
        method="ocr",
        width=w,
        height=h,
        tokens=orig_tokens,
        layout_rows=layout_rows,
        problem_regions=problem_regions,
        quality=q_dict,
        warnings=warnings,
        preview_data_url=preview_url,
        ocr_engine="azure-doc-intel",
    )


def ingest_document(
    data: bytes,
    pdf_password: str | None = None,
    include_preview: bool = False,
) -> tuple[str, list[IngestedPage]]:
    """Ingest PDF (digital, scanned, or hybrid) or Image (JPEG/PNG/WebP/HEIF/BMP/TIFF)."""
    file_type = validate_upload_bytes(data)

    if file_type != "pdf":
        bgr = decode_image(data)
        page = _ingest_bgr_page(bgr, page_number=1, strict_quality=True, include_preview=include_preview)
        return file_type, [page]

    doc = open_validated_pdf(data, pdf_password)
    try:
        zoom = 2.0
        mat = pymupdf.Matrix(zoom, zoom)
        pages: list[IngestedPage] = []
        for idx, pdf_page in enumerate(doc, start=1):
            raw_words = pdf_page.get_text("words") or []
            native_text = pdf_page.get_text("text").strip()
            has_digital = len(native_text) >= MIN_DIGITAL_CHARS and len(raw_words) >= 6
            is_hybrid_scan = has_digital and len(raw_words) < 18 and _has_dominant_scan_image(pdf_page)
            is_dig = has_digital and not is_hybrid_scan

            if not is_dig:
                pix = pdf_page.get_pixmap(matrix=mat, alpha=False)
                bgr = _pixmap_to_bgr(pix)
                pages.append(
                    _ingest_bgr_page(bgr, page_number=idx, strict_quality=True, include_preview=include_preview)
                )
                continue

            # Single-pass clean rasterization (`annots=False` ignores PDF pen/ink scribbles).
            pix_clean = pdf_page.get_pixmap(matrix=mat, alpha=False, annots=False)
            bgr_clean = _pixmap_to_bgr(pix_clean)
            h, w = bgr_clean.shape[:2]

            dig_tokens: list[OCRToken] = []
            for word in raw_words:
                wx0, wy0, wx1, wy1, wtext = word[0], word[1], word[2], word[3], str(word[4]).strip()
                if not wtext:
                    continue
                dig_tokens.append(
                    OCRToken(
                        text=wtext,
                        x0=round(max(0.0, float(wx0) * zoom), 1),
                        y0=round(max(0.0, float(wy0) * zoom), 1),
                        x1=round(min(float(w), float(wx1) * zoom), 1),
                        y1=round(min(float(h), float(wy1) * zoom), 1),
                        conf=1.0,
                    )
                )
            dig_tokens = deduplicate_overlapping_tokens(dig_tokens)
            graphic_tokens, graphic_warnings = _recover_digital_pdf_graphic_text(
                pdf_page, bgr_clean, dig_tokens, zoom
            )
            if graphic_tokens:
                dig_tokens = deduplicate_overlapping_tokens(dig_tokens + graphic_tokens)

            preview_url: str | None = None
            if include_preview:
                if pdf_page.first_annot is not None:
                    bgr_prev = _pixmap_to_bgr(pdf_page.get_pixmap(matrix=mat, alpha=False))
                else:
                    bgr_prev = bgr_clean
                preview_url = encode_preview_data_url(bgr_prev)[0]

            pages.append(
                IngestedPage(
                    page_number=idx,
                    method="digital_pdf",
                    width=w,
                    height=h,
                    tokens=dig_tokens,
                    layout_rows=[],
                    problem_regions=[],
                    quality={
                        "width": w,
                        "height": h,
                        "digital": True,
                        "native_text": True,
                        "graphic_header_tokens": len(graphic_tokens),
                    },
                    warnings=graphic_warnings,
                    preview_data_url=preview_url,
                    ocr_engine="pymupdf-native+azure" if graphic_tokens else "pymupdf-native",
                )
            )
        return "pdf", pages
    finally:
        doc.close()
