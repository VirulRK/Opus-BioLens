"""Magic-byte file detection, password-protected PDF unlocking, and unified OCRia-nano-1 ingestion."""
from __future__ import annotations

from dataclasses import dataclass, field
from typing import Any

import cv2
import fitz  # PyMuPDF (PDF unlock & preview rendering)
import numpy as np

from app.config import settings
from app.errors import ReportError
from app.pipeline.ocr import (
    OCRToken,
    deduplicate_overlapping_tokens,
    detect_leftover_ink,
    recover_missed_region,
    run_liteparse_structured,
)
from app.pipeline.preprocess import (
    decode_image,
    encode_preview_data_url,
    prepare_image,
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
    row_tokens: list[OCRToken] = field(default_factory=list)  # Deskewed coordinates (for accurate row grouping)
    row_width: int = 0
    layout_rows: list[str] = field(default_factory=list)  # LayoutNet + Y-ordered rows
    problem_regions: list[dict[str, Any]] = field(default_factory=list)
    quality: dict[str, Any] = field(default_factory=dict)
    warnings: list[str] = field(default_factory=list)
    preview_data_url: str | None = None
    ocr_engine: str = "ocria-nano-1"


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


def _ingest_bgr_page(
    bgr: np.ndarray,
    page_number: int,
    strict_quality: bool,
    include_preview: bool,
) -> IngestedPage:
    prepared = prepare_image(bgr, strict_quality=strict_quality)
    wh, ww = prepared.work_gray.shape[:2]
    ok, png_buf = cv2.imencode(".png", cv2.cvtColor(prepared.work_gray, cv2.COLOR_GRAY2BGR))
    if not ok:
        raise ReportError("ocr_failed", "Could not encode preprocessed page for LiteParse.", 500)
    lp_pages = run_liteparse_structured(png_buf.tobytes(), [(ww, wh)])
    work_tokens = lp_pages[0][0] if lp_pages else []
    layout_rows = lp_pages[0][1] if lp_pages else []
    if len(work_tokens) < 4 and not layout_rows:
        raise ReportError("no_text_found", "No readable text could be extracted. Please retake the photo clearly.", 422)

    work_tokens = deduplicate_overlapping_tokens(work_tokens)

    # Targeted second-pass OCR recovery on any missed ink regions (improves recall on faint/tilted text)
    initial_leftover = detect_leftover_ink(prepared.work_binary, work_tokens)
    recovered_any = False
    for region in initial_leftover[:8]:
        rec_toks = recover_missed_region(prepared.work_gray, region["bbox"])
        if rec_toks:
            work_tokens.extend(rec_toks)
            recovered_any = True
    if recovered_any:
        work_tokens = deduplicate_overlapping_tokens(work_tokens)
        layout_rows = []

    # Project OCR tokens from deskewed work space back onto ORIGINAL image coordinates
    orig_tokens: list[OCRToken] = []
    for tok in work_tokens:
        ox0, oy0, ox1, oy1 = prepared.project_box_to_original(tok.x0, tok.y0, tok.x1, tok.y1)
        orig_tokens.append(OCRToken(tok.text, ox0, oy0, ox1, oy1, tok.conf))
    orig_tokens = deduplicate_overlapping_tokens(orig_tokens)

    # Re-detect any STILL-unread ink regions so NO text area ever goes undetected
    leftover = detect_leftover_ink(prepared.work_binary, work_tokens)
    leftover_orig: list[dict[str, Any]] = []
    for region in leftover:
        bx0, by0, bx1, by1 = region["bbox"]
        ox0, oy0, ox1, oy1 = prepared.project_box_to_original(bx0, by0, bx1, by1)
        r_area = max(1.0, (ox1 - ox0) * (oy1 - oy0))
        green_overlap = 0.0
        for t in orig_tokens:
            if t.conf < 0.85:
                continue
            ix0, iy0 = max(ox0, t.x0), max(oy0, t.y0)
            ix1, iy1 = min(ox1, t.x1), min(oy1, t.y1)
            if ix1 > ix0 and iy1 > iy0:
                green_overlap += (ix1 - ix0) * (iy1 - iy0)
        if green_overlap / r_area > 0.35:
            continue
        leftover_orig.append({
            "reason": "unrecognized_text_region",
            "bbox": [ox0, oy0, ox1, oy1],
            "score": region.get("score"),
        })

    problem_regions: list[dict[str, Any]] = []
    for td in prepared.quality.tile_defects:
        tb = td["bbox"]
        if td["reason"] == "localized_blur":
            inside_toks = [t for t in orig_tokens if _box_intersects(tb, [t.x0, t.y0, t.x1, t.y1])]
            if inside_toks:
                mean_c = sum(t.conf for t in inside_toks) / len(inside_toks)
                has_low = any(t.conf < 0.65 for t in inside_toks)
                if mean_c >= 0.80 and not has_low:
                    continue
        problem_regions.append(td)

    problem_regions.extend(leftover_orig)

    warnings = [w for w in prepared.quality.warnings if w != "partial_unreadable_regions"]
    if any(r["reason"] != "unrecognized_text_region" for r in problem_regions):
        warnings.append("partial_unreadable_regions")
    if leftover_orig and "unrecognized_text_regions" not in warnings:
        warnings.append("unrecognized_text_regions")

    preview_url = encode_preview_data_url(bgr)[0] if include_preview else None

    h, w = bgr.shape[:2]
    return IngestedPage(
        page_number=page_number,
        method="ocr",
        width=w,
        height=h,
        tokens=orig_tokens,
        row_tokens=work_tokens,
        row_width=prepared.work_gray.shape[1],
        layout_rows=layout_rows,
        problem_regions=problem_regions,
        quality=prepared.quality.to_dict(),
        warnings=warnings,
        preview_data_url=preview_url,
        ocr_engine="ocria-nano-1",
    )


def ingest_document(
    data: bytes,
    pdf_password: str | None = None,
    include_preview: bool = False,
) -> tuple[str, list[IngestedPage]]:
    """Ingest PDF (digital, scanned, or hybrid) or Image (JPEG/PNG/WebP/HEIF/BMP/TIFF) via OCRia-nano-1."""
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

        unlocked_bytes = doc.tobytes() if pdf_password else data
        zoom = 2.0
        mat = fitz.Matrix(zoom, zoom)
        rendered_pages: list[tuple[np.ndarray, bool]] = []
        page_sizes: list[tuple[int, int]] = []
        for pdf_page in doc:
            is_dig = len(pdf_page.get_text("text").strip()) >= MIN_DIGITAL_CHARS
            pix = pdf_page.get_pixmap(matrix=mat, alpha=False)
            bgr = _pixmap_to_bgr(pix)
            h, w = bgr.shape[:2]
            rendered_pages.append((bgr, is_dig))
            page_sizes.append((w, h))

        lp_results = run_liteparse_structured(unlocked_bytes, page_sizes)
        pages: list[IngestedPage] = []
        for idx, (bgr, is_dig) in enumerate(rendered_pages, start=1):
            h, w = bgr.shape[:2]
            toks, l_rows = lp_results[idx - 1] if idx - 1 < len(lp_results) else ([], [])
            toks = deduplicate_overlapping_tokens(toks)
            preview_url = encode_preview_data_url(bgr)[0] if include_preview else None
            pages.append(
                IngestedPage(
                    page_number=idx,
                    method="digital_pdf" if is_dig else "ocr",
                    width=w,
                    height=h,
                    tokens=toks,
                    layout_rows=l_rows,
                    quality={"width": w, "height": h, "digital": is_dig, "layoutnet": True},
                    preview_data_url=preview_url,
                    ocr_engine="ocria-nano-1",
                )
            )
        return "pdf", pages
    finally:
        doc.close()
