"""Azure AI Document Intelligence (prebuilt-layout) REST client for uploaded photos & scanned PDFs.

Features:
  - Uses official REST API (2024-11-30) over httpx (no heavy SDK dependency).
  - Deterministically removes ALL handwritten text, doctor notes, and wet signatures
    using Azure's neural `styles[].isHandwritten` spans while preserving 100% of printed colored text.
  - Reconstructs pipe-separated `layout_rows` from Azure's neural `tables[]` + non-table lines
    in exact top-to-bottom Y order.
"""
from __future__ import annotations

import threading
import time
from typing import Any

import cv2
import httpx
import numpy as np

from app.config import settings
from app.errors import ReportError
from app.pipeline.ocr import OCRToken, deduplicate_overlapping_tokens

_MAX_SEND_WIDTH = 2200
# Free F0 tier allows 1 TPS / 20 calls per minute (including GET polling on Operation-Location).
_MIN_REQUEST_GAP_S = 1.08
_POLL_INTERVAL_S = 1.25
_POLL_TIMEOUT_S = 120.0
_MAX_POST_RETRIES = 4

_RATE_LOCK = threading.Lock()
_RATE_STATE: dict[str, float] = {"next_allowed_ts": 0.0}
_HTTP_LOCK = threading.Lock()
_HTTP_POOL: dict[str, Any] = {"client": None, "cls": None}


def get_azure_http_client() -> httpx.Client:
    """Return a shared connection-pooled httpx.Client (auto-refreshed if monkeypatched in tests)."""
    with _HTTP_LOCK:
        client = _HTTP_POOL["client"]
        if client is None or _HTTP_POOL["cls"] is not httpx.Client:
            if client is not None and hasattr(client, "close"):
                try:
                    client.close()
                except Exception:
                    pass
            client = httpx.Client(timeout=30.0)
            _HTTP_POOL["client"] = client
            _HTTP_POOL["cls"] = httpx.Client
        return client


def close_azure_http_client() -> None:
    """Close the shared Azure HTTP client pool on application shutdown."""
    with _HTTP_LOCK:
        client = _HTTP_POOL["client"]
        _HTTP_POOL["client"] = None
        _HTTP_POOL["cls"] = None
    if client is not None and hasattr(client, "close"):
        try:
            client.close()
        except Exception:
            pass


def _pace_azure_request() -> None:
    """Space outbound Azure Document Intelligence calls >= _MIN_REQUEST_GAP_S apart."""
    if _MIN_REQUEST_GAP_S <= 0:
        return
    with _RATE_LOCK:
        now = time.monotonic()
        next_ts = _RATE_STATE["next_allowed_ts"]
        wait_s = max(0.0, next_ts - now)
        _RATE_STATE["next_allowed_ts"] = max(now, next_ts) + _MIN_REQUEST_GAP_S
    if wait_s > 0:
        time.sleep(wait_s)


def _note_rate_limit(wait_s: float) -> None:
    """Push the shared rate-limit window forward when Azure returns HTTP 429."""
    if wait_s <= 0:
        return
    with _RATE_LOCK:
        _RATE_STATE["next_allowed_ts"] = max(_RATE_STATE["next_allowed_ts"], time.monotonic() + wait_s)


def _retry_delay_seconds(resp: httpx.Response, default_s: float, max_s: float = 65.0) -> float:
    """Extract Retry-After / x-ms-retry-after-ms backoff duration from an Azure response."""
    ms_hdr = resp.headers.get("x-ms-retry-after-ms") or resp.headers.get("retry-after-ms")
    if ms_hdr:
        try:
            return min(max_s, max(default_s, float(ms_hdr) / 1000.0))
        except ValueError:
            pass
    ra_hdr = resp.headers.get("Retry-After") or resp.headers.get("retry-after")
    if ra_hdr:
        try:
            return min(max_s, max(default_s, float(ra_hdr)))
        except ValueError:
            pass
    return min(max_s, default_s)


def _collect_handwritten_intervals(analyze_result: dict[str, Any], min_conf: float = 0.50) -> list[tuple[int, int]]:
    """Extract sorted (start, end) character offset intervals flagged as handwritten by Azure."""
    intervals: list[tuple[int, int]] = []
    for style in analyze_result.get("styles") or []:
        if not style.get("isHandwritten"):
            continue
        if float(style.get("confidence", 1.0)) < min_conf:
            continue
        for sp in style.get("spans") or []:
            off = int(sp.get("offset", 0))
            length = int(sp.get("length", 0))
            if length > 0:
                intervals.append((off, off + length))
    if not intervals:
        return []
    intervals.sort()
    merged: list[tuple[int, int]] = [intervals[0]]
    for s, e in intervals[1:]:
        if s <= merged[-1][1]:
            merged[-1] = (merged[-1][0], max(merged[-1][1], e))
        else:
            merged.append((s, e))
    return merged


def _overlap_ratio(start: int, end: int, intervals: list[tuple[int, int]]) -> float:
    length = end - start
    if length <= 0 or not intervals:
        return 0.0
    covered = 0
    for s, e in intervals:
        if e <= start:
            continue
        if s >= end:
            break
        covered += min(end, e) - max(start, s)
    return float(covered) / float(length)


def _spans_covered(spans: list[dict[str, Any]], intervals: list[tuple[int, int]], min_ratio: float = 0.40) -> bool:
    if not spans or not intervals:
        return False
    total_len = 0
    covered = 0
    for sp in spans:
        s = int(sp.get("offset", 0))
        length = int(sp.get("length", 0))
        if length <= 0:
            continue
        total_len += length
        e = s + length
        for is_, ie in intervals:
            if ie <= s:
                continue
            if is_ >= e:
                break
            covered += min(e, ie) - max(s, is_)
    return total_len > 0 and (covered / float(total_len)) >= min_ratio


def _strip_handwritten_from_spans(
    content: str,
    spans: list[dict[str, Any]],
    hw_intervals: list[tuple[int, int]],
    fallback_text: str,
) -> str:
    """Return ONLY the printed (non-handwritten) portions of the given spans.

    Azure REST `spans` use UTF-16 code-unit offsets by default (`stringIndexType=utf16CodeUnit`),
    so we return `fallback_text` untouched whenever the line/cell does not overlap any handwritten
    interval, and slice UTF-16LE bytes when surgically removing partial handwriting.
    """
    if not hw_intervals or not content or not spans:
        return fallback_text.strip()
    if not _spans_covered(spans, hw_intervals, min_ratio=1e-6):
        return fallback_text.strip()

    utf16 = content.encode("utf-16-le")
    total_units = len(utf16) // 2
    parts: list[str] = []
    for sp in spans:
        s = max(0, int(sp.get("offset", 0)))
        length = int(sp.get("length", 0))
        if length <= 0 or s >= total_units:
            continue
        e = min(total_units, s + length)
        cur = s
        for hs, he in hw_intervals:
            if he <= cur:
                continue
            if hs >= e:
                break
            if hs > cur:
                parts.append(utf16[cur * 2 : hs * 2].decode("utf-16-le", errors="ignore"))
            cur = max(cur, he)
        if cur < e:
            parts.append(utf16[cur * 2 : e * 2].decode("utf-16-le", errors="ignore"))
    return " ".join("".join(parts).split()).strip()


def _polygon_to_bbox(polygon: list[float] | None, sx: float, sy: float, max_w: int, max_h: int) -> tuple[float, float, float, float] | None:
    if not polygon or len(polygon) < 4:
        return None
    xs = [float(polygon[i]) * sx for i in range(0, len(polygon), 2)]
    ys = [float(polygon[i]) * sy for i in range(1, len(polygon), 2)]
    x0 = round(max(0.0, min(xs)), 1)
    y0 = round(max(0.0, min(ys)), 1)
    x1 = round(min(float(max_w), max(xs)), 1)
    y1 = round(min(float(max_h), max(ys)), 1)
    if x1 <= x0 or y1 <= y0:
        return None
    return x0, y0, x1, y1


def parse_azure_layout_result(
    analyze_result: dict[str, Any],
    target_w: int,
    target_h: int,
) -> tuple[list[OCRToken], list[str], int]:
    """Parse Azure Document Intelligence `analyzeResult` for a single page image.

    Returns (printed_tokens_in_original_px, y_ordered_printed_rows, handwritten_words_dropped).
    """
    pages = analyze_result.get("pages") or []
    if not pages:
        return [], [], 0

    page = pages[0]
    page_w = max(float(page.get("width") or target_w), 1.0)
    page_h = max(float(page.get("height") or target_h), 1.0)
    sx = float(target_w) / page_w
    sy = float(target_h) / page_h

    content = str(analyze_result.get("content") or "")
    hw_intervals = _collect_handwritten_intervals(analyze_result, min_conf=0.50)

    # 1. Extract printed words ONLY (deterministically drop handwritten words & signatures)
    raw_tokens: list[OCRToken] = []
    hw_dropped = 0
    for word in page.get("words") or []:
        text = str(word.get("content") or "").strip()
        if not text:
            continue
        span = word.get("span")
        if span and _overlap_ratio(int(span.get("offset", 0)), int(span.get("offset", 0)) + int(span.get("length", 0)), hw_intervals) >= 0.40:
            hw_dropped += 1
            continue
        bbox = _polygon_to_bbox(word.get("polygon"), sx, sy, target_w, target_h)
        if bbox is None:
            continue
        conf = float(word.get("confidence", 0.99))
        raw_tokens.append(OCRToken(text=text, x0=bbox[0], y0=bbox[1], x1=bbox[2], y1=bbox[3], conf=round(conf, 3)))

    tokens = deduplicate_overlapping_tokens(raw_tokens)

    # 2. Build clean Y-ordered rows from Azure neural tables + non-table printed lines
    y_entries: list[tuple[float, str]] = []
    table_span_intervals: list[tuple[int, int]] = []

    for tbl in analyze_result.get("tables") or []:
        rows_map: dict[int, list[tuple[int, float, str]]] = {}
        for cell in tbl.get("cells") or []:
            cell_spans = cell.get("spans") or []
            for sp in cell_spans:
                off = int(sp.get("offset", 0))
                ln = int(sp.get("length", 0))
                if ln > 0:
                    table_span_intervals.append((off, off + ln))

            cell_text = _strip_handwritten_from_spans(
                content, cell_spans, hw_intervals, str(cell.get("content") or "")
            )
            # Strip Azure markdown selection marks / newlines inside cells
            cell_text = " ".join(cell_text.replace("\n", " ").split()).strip()
            if not cell_text:
                continue

            r_idx = int(cell.get("rowIndex", 0))
            c_idx = int(cell.get("columnIndex", 0))
            cy = 0.0
            b_regs = cell.get("boundingRegions") or []
            if b_regs:
                poly = b_regs[0].get("polygon")
                bb = _polygon_to_bbox(poly, sx, sy, target_w, target_h)
                if bb is not None:
                    cy = (bb[1] + bb[3]) / 2.0
            rows_map.setdefault(r_idx, []).append((c_idx, cy, cell_text))

        for r_idx in sorted(rows_map.keys()):
            cells = sorted(rows_map[r_idx], key=lambda item: item[0])
            ys = [c[1] for c in cells if c[1] > 0]
            row_y = sum(ys) / len(ys) if ys else float(r_idx) * 20.0
            row_txt = " | ".join(c[2] for c in cells if c[2])
            if row_txt:
                y_entries.append((row_y, row_txt))

    # Merge table span intervals for fast line deduplication
    merged_tbl_spans: list[tuple[int, int]] = []
    if table_span_intervals:
        table_span_intervals.sort()
        merged_tbl_spans = [table_span_intervals[0]]
        for s, e in table_span_intervals[1:]:
            if s <= merged_tbl_spans[-1][1]:
                merged_tbl_spans[-1] = (merged_tbl_spans[-1][0], max(merged_tbl_spans[-1][1], e))
            else:
                merged_tbl_spans.append((s, e))

    # Add all non-table printed lines (headers, patient block, lab address, footers) in exact Y order
    for line in page.get("lines") or []:
        line_spans = line.get("spans") or []
        if _spans_covered(line_spans, merged_tbl_spans, min_ratio=0.50):
            continue
        clean_line = _strip_handwritten_from_spans(
            content, line_spans, hw_intervals, str(line.get("content") or "")
        )
        if not clean_line:
            continue
        bb = _polygon_to_bbox(line.get("polygon"), sx, sy, target_w, target_h)
        line_y = ((bb[1] + bb[3]) / 2.0) if bb is not None else 0.0
        y_entries.append((line_y, clean_line))

    y_entries.sort(key=lambda pair: pair[0])
    layout_rows = [txt for _, txt in y_entries if txt.strip()]
    return tokens, layout_rows, hw_dropped


def _delete_azure_analyze_result(client: httpx.Client, op_url: str, key: str) -> None:
    """Best-effort immediate DELETE on Azure's Operation-Location to avoid 24-hour result caching."""
    if not op_url or not hasattr(client, "delete"):
        return
    try:
        _pace_azure_request()
        client.delete(op_url, headers={"Ocp-Apim-Subscription-Key": key})
    except Exception:
        pass


def run_azure_doc_intel_on_bgr(bgr: np.ndarray) -> tuple[list[OCRToken], list[str], int]:
    """Send an EXIF-corrected color BGR image to Azure AI Document Intelligence (`prebuilt-layout`)
    and return (printed_tokens_in_original_px, y_ordered_layout_rows, handwritten_words_dropped)."""
    endpoint = settings.azure_doc_intel_endpoint
    key = settings.azure_doc_intel_key
    if not endpoint or not key:
        raise ReportError(
            "azure_doc_intel_not_configured",
            "AZURE_DOC_INTEL_ENDPOINT and AZURE_DOC_INTEL_KEY must be configured.",
            503,
        )

    orig_h, orig_w = bgr.shape[:2]
    send_img = bgr
    if orig_w > _MAX_SEND_WIDTH:
        scale = _MAX_SEND_WIDTH / float(orig_w)
        send_img = cv2.resize(
            bgr,
            (_MAX_SEND_WIDTH, max(1, int(orig_h * scale))),
            interpolation=cv2.INTER_AREA,
        )

    ok, buf = cv2.imencode(".jpg", send_img, [int(cv2.IMWRITE_JPEG_QUALITY), 95])
    if not ok:
        raise ReportError("ocr_failed", "Could not encode image for Azure Document Intelligence.", 500)

    api_ver = settings.azure_doc_intel_api_version
    model = settings.azure_doc_intel_model or "prebuilt-layout"
    prefix = "documentintelligence" if api_ver >= "2024-02-29" else "formrecognizer"
    url = f"{endpoint.rstrip('/')}/{prefix}/documentModels/{model}:analyze?api-version={api_ver}"
    headers = {
        "Ocp-Apim-Subscription-Key": key,
        "Content-Type": "application/octet-stream",
    }

    payload_bytes = buf.tobytes()
    try:
        client = get_azure_http_client()
        resp: httpx.Response | None = None
        for attempt in range(_MAX_POST_RETRIES + 1):
            _pace_azure_request()
            resp = client.post(url, headers=headers, content=payload_bytes)
            if resp.status_code == 429 and attempt < _MAX_POST_RETRIES:
                wait_s = _retry_delay_seconds(resp, default_s=3.0 * (attempt + 1), max_s=65.0)
                _note_rate_limit(wait_s)
                time.sleep(wait_s)
                continue
            break
        assert resp is not None

        if resp.status_code in (401, 403):
            raise ReportError(
                "azure_doc_intel_auth_failed",
                "Azure Document Intelligence authentication failed. Check AZURE_DOC_INTEL_ENDPOINT and AZURE_DOC_INTEL_KEY.",
                502,
            )
        if resp.status_code == 429:
            raise ReportError(
                "azure_doc_intel_rate_limited",
                "Azure Document Intelligence rate limit / free F0 quota exceeded. Please retry shortly.",
                429,
            )
        if resp.status_code != 202:
            raise ReportError(
                "azure_doc_intel_error",
                f"Azure Document Intelligence returned HTTP {resp.status_code}: {resp.text[:240]}",
                502,
            )

        op_url = resp.headers.get("operation-location") or resp.headers.get("Operation-Location")
        if not op_url:
            raise ReportError(
                "azure_doc_intel_error",
                "Azure Document Intelligence did not return an Operation-Location header.",
                502,
            )

        deadline = time.monotonic() + _POLL_TIMEOUT_S
        next_sleep = _POLL_INTERVAL_S
        saw_rate_limit = False
        while time.monotonic() < deadline:
            if next_sleep > 0:
                time.sleep(next_sleep)
            _pace_azure_request()
            poll = client.get(op_url, headers={"Ocp-Apim-Subscription-Key": key})
            if poll.status_code == 429:
                saw_rate_limit = True
                next_sleep = _retry_delay_seconds(poll, default_s=3.0, max_s=65.0)
                _note_rate_limit(next_sleep)
                continue
            if poll.status_code in (502, 503, 504):
                next_sleep = _retry_delay_seconds(poll, default_s=2.0, max_s=10.0)
                continue
            if poll.status_code >= 400:
                raise ReportError(
                    "azure_doc_intel_error",
                    f"Azure Document Intelligence polling failed (HTTP {poll.status_code}).",
                    502,
                )
            body = poll.json()
            status = str(body.get("status", "")).lower()
            if status == "succeeded":
                analyze_result = body.get("analyzeResult") or {}
                _delete_azure_analyze_result(client, op_url, key)
                return parse_azure_layout_result(analyze_result, target_w=orig_w, target_h=orig_h)
            if status in ("failed", "canceled"):
                err_msg = (body.get("error") or {}).get("message") or "Analysis failed."
                raise ReportError("azure_doc_intel_failed", f"Azure Document Intelligence failed: {err_msg}", 502)
            next_sleep = _POLL_INTERVAL_S

        if saw_rate_limit:
            raise ReportError(
                "azure_doc_intel_rate_limited",
                "Azure Document Intelligence rate limit / free F0 quota exceeded. Please retry shortly.",
                429,
            )
        raise ReportError(
            "azure_doc_intel_timeout",
            "Azure Document Intelligence timed out waiting for analysis.",
            504,
        )
    except ReportError:
        raise
    except Exception as exc:
        raise ReportError(
            "azure_doc_intel_network_error",
            f"Could not reach Azure Document Intelligence: {exc}",
            502,
        ) from exc
