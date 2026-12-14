"""Shared OCR token structure and overlap deduplication utilities."""
from __future__ import annotations

from dataclasses import dataclass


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
