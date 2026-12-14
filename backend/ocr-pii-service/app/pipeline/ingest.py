"""Magic-byte file detection, password-protected PDF unlocking, native digital PDF extraction
(PyMuPDF), and Azure AI Document Intelligence (prebuilt-layout) photo/scanned-PDF ingestion."""
from __future__ import annotations

from dataclasses import dataclass, field
from typing import Any

import cv2
import fitz  # PyMuPDF (PDF unlock, native text & preview rendering)
import numpy as np

from app.config import settings
from app.errors import ReportError
from app.pipeline.azure_doc_intel import run_azure_doc_intel_on_bgr
from app.pipeline.ocr import OCRToken, deduplicate_overlapping_tokens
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


@dataclass
class IngestedPage:
    page_number: int
    method: str  # "digital_pdf" | "ocr"
    width: int
    height: int
    tokens: list[OCRToken]  # Original image coordinates (for exact UI overlays)
    row_tokens: list[OCRToken] = field(default_factory=list)
    row_width: int = 0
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


def _pixmap_to_bgr(pix: fitz.Pixmap) -> np.ndarray:
    arr = np.frombuffer(pix.samples, dtype=np.uint8).reshape(pix.height, pix.width, pix.n)
    if pix.n == 4:
        return cv2.cvtColor(arr, cv2.COLOR_RGBA2BGR)
    if pix.n == 3:
        return cv2.cvtColor(arr, cv2.COLOR_RGB2BGR)
    return cv2.cvtColor(arr, cv2.COLOR_GRAY2BGR)


def _box_intersects(a: list[float], b: list[float]) -> bool:
    return min(a[2], b[2]) > max(a[0], b[0]) and min(a[3], b[3]) > max(a[1], b[1])


def _has_dominant_scan_image(pdf_page: fitz.Page) -> bool:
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
            if min(x1, mx1) > max(x0, mx0) - 12 and min(y1, my1) > max(y0, my0) - 12:
                merged[i] = (min(x0, mx0), min(y0, my0), max(x1, mx1), max(y1, my1))
                placed = True
                break
        if not placed:
            merged.append(box)
    return merged


def _recover_digital_pdf_graphic_text(
    pdf_page: fitz.Page,
    bgr_no_annots: np.ndarray,
    dig_tokens: list[OCRToken],
    zoom: float,
) -> list[OCRToken]:
    """Recover printed text inside embedded raster banners or vector-outlined graphics
    (e.g., hospital letterheads, addresses, hotlines, emails) on digital PDFs via Azure
    Document Intelligence (with annots=False and isHandwritten stripping so zero handwriting
    ever passes). Skips silently if Azure credentials are not configured on a digital PDF."""
    if not settings.azure_doc_intel_configured:
        return []

    h, w = bgr_no_annots.shape[:2]
    if h < 80 or w < 80:
        return []

    ink_full = _to_ink_gray(suppress_colored_watermarks(bgr_no_annots))
    candidates: list[tuple[int, int, int, int]] = []

    # 1. Top letterhead band above the first native PDF text line
    if dig_tokens:
        min_y = int(min(t.y0 for t in dig_tokens))
        if min_y >= 50:
            top_h = min(h, min_y + 8)
            strip = ink_full[0:top_h, 0:w]
            if float(np.mean(strip < 185)) >= 0.0025:
                candidates.append((0, 0, w, top_h))

    # 2. Any wide embedded raster image banner not already covered by native PDF text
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
        if iw_pt < page_w_pt * 0.30 or ih_pt < 26.0:
            continue
        ix0 = max(0, int(float(bbox[0]) * zoom))
        iy0 = max(0, int(float(bbox[1]) * zoom))
        ix1 = min(w, int(float(bbox[2]) * zoom))
        iy1 = min(h, int(float(bbox[3]) * zoom))
        if ix1 - ix0 < 120 or iy1 - iy0 < 30:
            continue
        area = float((ix1 - ix0) * (iy1 - iy0))
        covered = 0.0
        for t in dig_tokens:
            ox0, oy0 = max(float(ix0), t.x0), max(float(iy0), t.y0)
            ox1, oy1 = min(float(ix1), t.x1), min(float(iy1), t.y1)
            if ox1 > ox0 and oy1 > oy0:
                covered += (ox1 - ox0) * (oy1 - oy0)
        if covered / area < 0.25:
            candidates.append((ix0, iy0, ix1, iy1))

    regions = _merge_boxes(candidates)
    if not regions:
        return []

    recovered: list[OCRToken] = []
    for rx0, ry0, rx1, ry1 in regions:
        crop_bgr = bgr_no_annots[ry0:ry1, rx0:rx1]
        ch, cw = crop_bgr.shape[:2]
        if ch < 20 or cw < 60:
            continue
        try:
            raw_toks, _rows, _hw = run_azure_doc_intel_on_bgr(crop_bgr)
        except Exception:
            continue

        for tok in raw_toks:
            txt = tok.text.strip()
            if not txt or not any(c.isalnum() for c in txt):
                continue
            if tok.conf < 0.72 or (len(txt) == 1 and tok.conf < 0.90):
                continue
            gx0 = round(rx0 + tok.x0, 1)
            gy0 = round(ry0 + tok.y0, 1)
            gx1 = round(rx0 + tok.x1, 1)
            gy1 = round(ry0 + tok.y1, 1)
            overlaps_native = False
            g_area = max(1.0, (gx1 - gx0) * (gy1 - gy0))
            for nt in dig_tokens:
                ix0, iy0 = max(gx0, nt.x0), max(gy0, nt.y0)
                ix1, iy1 = min(gx1, nt.x1), min(gy1, nt.y1)
                if ix1 > ix0 and iy1 > iy0 and ((ix1 - ix0) * (iy1 - iy0)) / g_area > 0.25:
                    overlaps_native = True
                    break
            if not overlaps_native:
                recovered.append(OCRToken(txt, gx0, gy0, gx1, gy1, round(tok.conf, 3)))

    return recovered


def _ingest_bgr_page(
    bgr: np.ndarray,
    page_number: int,
    strict_quality: bool,
    include_preview: bool,
) -> IngestedPage:
    """Ingest a photo or scanned PDF page strictly via local quality gate + Azure Document
    Intelligence (`prebuilt-layout`). No local OCR fallback."""
    if not settings.azure_doc_intel_configured:
        raise ReportError(
            "azure_doc_intel_not_configured",
            "Azure Document Intelligence is not configured. Set AZURE_DOC_INTEL_ENDPOINT and AZURE_DOC_INTEL_KEY.",
            503,
        )

    quality = assess_quality(bgr, strict=strict_quality)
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
            inside_toks = [t for t in orig_tokens if _box_intersects(tb, [t.x0, t.y0, t.x1, t.y1])]
            if inside_toks:
                mean_c = sum(t.conf for t in inside_toks) / len(inside_toks)
                min_c = min(t.conf for t in inside_toks)
                if mean_c >= 0.90 and min_c >= 0.85:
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
    h, w = bgr.shape[:2]
    q_dict = quality.to_dict()
    q_dict["handwritten_words_dropped"] = hw_dropped
    return IngestedPage(
        page_number=page_number,
        method="ocr",
        width=w,
        height=h,
        tokens=orig_tokens,
        row_tokens=orig_tokens,
        row_width=w,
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
    if len(data) > settings.max_file_bytes:
        raise ReportError("file_too_large", "Uploaded file exceeds the 10 MB limit.", 413)

    file_type = detect_file_type(data)
    if file_type == "unknown":
        raise ReportError(
            "unsupported_file_type",
            "Only PDF, JPEG, PNG, WebP, HEIF/HEIC, BMP, and TIFF files are supported.",
            415,
        )

    if file_type != "pdf":
        bgr = decode_image(data)
        page = _ingest_bgr_page(bgr, page_number=1, strict_quality=True, include_preview=include_preview)
        return file_type, [page]

    try:
        doc = fitz.open(stream=data, filetype="pdf")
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

        zoom = 2.0
        mat = fitz.Matrix(zoom, zoom)
        pages: list[IngestedPage] = []
        for idx, pdf_page in enumerate(doc, start=1):
            raw_words = pdf_page.get_text("words") or []
            native_text = pdf_page.get_text("text").strip()
            has_digital = len(native_text) >= MIN_DIGITAL_CHARS and len(raw_words) >= 6
            is_hybrid_scan = has_digital and len(raw_words) < 18 and _has_dominant_scan_image(pdf_page)
            is_dig = has_digital and not is_hybrid_scan

            pix = pdf_page.get_pixmap(matrix=mat, alpha=False)
            bgr = _pixmap_to_bgr(pix)
            h, w = bgr.shape[:2]

            if not is_dig:
                pages.append(
                    _ingest_bgr_page(bgr, page_number=idx, strict_quality=True, include_preview=include_preview)
                )
                continue

            # Digital PDF page: extract 100% of native printed text regardless of color (black, red,
            # blue, green), PLUS recover any embedded raster/vector hospital letterhead via Azure
            # with annots=False so handwritten PDF ink annotations are completely ignored.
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
            pix_clean = pdf_page.get_pixmap(matrix=mat, alpha=False, annots=False)
            bgr_clean = _pixmap_to_bgr(pix_clean)
            graphic_tokens = _recover_digital_pdf_graphic_text(pdf_page, bgr_clean, dig_tokens, zoom)
            if graphic_tokens:
                dig_tokens = deduplicate_overlapping_tokens(dig_tokens + graphic_tokens)
            preview_url = encode_preview_data_url(bgr)[0] if include_preview else None
            pages.append(
                IngestedPage(
                    page_number=idx,
                    method="digital_pdf",
                    width=w,
                    height=h,
                    tokens=dig_tokens,
                    row_tokens=dig_tokens,
                    row_width=w,
                    layout_rows=[],
                    problem_regions=[],
                    quality={
                        "width": w,
                        "height": h,
                        "digital": True,
                        "native_text": True,
                        "graphic_header_tokens": len(graphic_tokens),
                    },
                    warnings=[],
                    preview_data_url=preview_url,
                    ocr_engine="pymupdf-native+azure" if graphic_tokens else "pymupdf-native",
                )
            )
        return "pdf", pages
    finally:
        doc.close()
