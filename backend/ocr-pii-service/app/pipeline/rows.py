"""Multi-column X-gap clustering and row reconstruction preserving column spacing and confidence."""
from __future__ import annotations

from dataclasses import dataclass

from app.pipeline.ocr import OCRToken


@dataclass
class ReconstructedRow:
    page: int
    row_index: int
    column_group: int
    text: str
    confidence: float | None
    tokens: list[OCRToken]


def _is_alpha_label(tok: OCRToken) -> bool:
    """True if token looks like a real word/test name (not a number, unit, flag, or reference range)."""
    txt = tok.text.strip(".,:;()[]%*/+-<>")
    if len(txt) < 3 or any(ch.isdigit() for ch in txt):
        return False
    low = txt.lower()
    if low in {"g/dl", "mg/dl", "mmol/l", "miu/l", "fl", "pg", "mlt", "high", "low", "flag", "ref", "reference", "value", "normal", "negative", "positive", "trace"}:
        return False
    return sum(ch.isalpha() for ch in txt) >= 3


def _detect_column_split(tokens: list[OCRToken], page_width: int) -> float | None:
    """Detect a true side-by-side 2-column table (both halves must contain alphabetic test names, not just units/ranges)."""
    if len(tokens) < 20 or page_width <= 0:
        return None
    ys = [t.y0 for t in tokens]
    min_y, max_y = min(ys), max(ys)
    body_top = min_y + 0.18 * (max_y - min_y)
    body_bot = min_y + 0.88 * (max_y - min_y)
    body = [t for t in tokens if body_top <= t.y0 <= body_bot]
    if len(body) < 16:
        return None

    gutter_half = max(18.0, page_width * 0.022)
    best_x = None
    best_crossings = 999999
    for pct in range(44, 57, 2):
        cx = page_width * (pct / 100.0)
        crossings = sum(1 for t in body if t.x0 < cx + gutter_half and t.x1 > cx - gutter_half)
        left_toks = [t for t in body if t.x1 <= cx - gutter_half]
        right_toks = [t for t in body if t.x0 >= cx + gutter_half]
        left_labels = sum(1 for t in left_toks if _is_alpha_label(t))
        right_labels = sum(1 for t in right_toks if _is_alpha_label(t))
        # A real 2-column report has substantial alphabetic test names on BOTH halves (not just units/numbers on the right)
        if len(left_toks) >= 8 and len(right_toks) >= 8 and left_labels >= 5 and right_labels >= 5 and crossings < best_crossings:
            best_crossings = crossings
            best_x = cx

    if best_x is not None and best_crossings <= max(1, int(len(body) * 0.02)):
        return best_x
    return None


def _group_column_tokens(
    tokens: list[OCRToken],
    page: int,
    col_group: int,
    start_row_idx: int,
    is_digital: bool,
) -> list[ReconstructedRow]:
    if not tokens:
        return []
    heights = sorted(max(4.0, t.y1 - t.y0) for t in tokens)
    med_h = heights[len(heights) // 2]

    sorted_toks = sorted(tokens, key=lambda t: ((t.y0 + t.y1) / 2.0, t.x0))
    lines: list[list[OCRToken]] = []
    line_ys: list[float] = []
    line_hs: list[float] = []
    line_spans: list[tuple[float, float]] = []

    for tok in sorted_toks:
        cy = (tok.y0 + tok.y1) / 2.0
        tok_h = max(4.0, tok.y1 - tok.y0)
        same_line = False
        if lines:
            ly0, ly1 = line_spans[-1]
            local_h = min(tok_h, line_hs[-1])
            local_y_tol = max(2.5, local_h * 0.42)
            v_overlap = min(tok.y1, ly1) - max(tok.y0, ly0)
            if abs(cy - line_ys[-1]) <= local_y_tol and (
                v_overlap >= local_h * 0.20 or abs(cy - line_ys[-1]) <= local_h * 0.28
            ):
                same_line = True
        if same_line:
            lines[-1].append(tok)
            line_ys[-1] = sum((t.y0 + t.y1) / 2.0 for t in lines[-1]) / len(lines[-1])
            line_hs[-1] = sum(max(4.0, t.y1 - t.y0) for t in lines[-1]) / len(lines[-1])
            line_spans[-1] = (
                min(t.y0 for t in lines[-1]),
                max(t.y1 for t in lines[-1]),
            )
        else:
            lines.append([tok])
            line_ys.append(cy)
            line_hs.append(tok_h)
            line_spans.append((tok.y0, tok.y1))

    rows: list[ReconstructedRow] = []
    for offset, line in enumerate(lines):
        line.sort(key=lambda t: t.x0)
        line_avg_h = sum(max(4.0, t.y1 - t.y0) for t in line) / len(line)
        gap_thresh = min(med_h, line_avg_h) * 2.8
        # Preserve wide horizontal column gaps with " | " so columns stay clear for AI & PII masking
        parts: list[str] = [line[0].text]
        for prev, curr in zip(line, line[1:]):
            gap = curr.x0 - prev.x1
            if gap > gap_thresh:
                parts.append(" | ")
            else:
                parts.append(" ")
            parts.append(curr.text)
        text = "".join(parts).strip()
        conf = 1.0 if is_digital else round(min(t.conf for t in line), 3)
        rows.append(
            ReconstructedRow(
                page=page,
                row_index=start_row_idx + offset,
                column_group=col_group,
                text=text,
                confidence=conf,
                tokens=line,
            )
        )
    return rows


def build_rows(
    tokens: list[OCRToken],
    page: int,
    page_width: int,
    is_digital: bool,
) -> list[ReconstructedRow]:
    """Reconstruct table rows, separating side-by-side 2-column layouts when detected."""
    if not tokens:
        return []
    split_x = _detect_column_split(tokens, page_width)
    if split_x is None:
        return _group_column_tokens(tokens, page, col_group=0, start_row_idx=0, is_digital=is_digital)

    ys = [t.y0 for t in tokens]
    header_cutoff = min(ys) + 0.18 * (max(ys) - min(ys))
    header = [t for t in tokens if t.y0 < header_cutoff]
    left = [t for t in tokens if t.y0 >= header_cutoff and (t.x0 + t.x1) / 2.0 < split_x]
    right = [t for t in tokens if t.y0 >= header_cutoff and (t.x0 + t.x1) / 2.0 >= split_x]

    out: list[ReconstructedRow] = []
    out.extend(_group_column_tokens(header, page, col_group=0, start_row_idx=len(out), is_digital=is_digital))
    out.extend(_group_column_tokens(left, page, col_group=1, start_row_idx=len(out), is_digital=is_digital))
    out.extend(_group_column_tokens(right, page, col_group=2, start_row_idx=len(out), is_digital=is_digital))
    return out
