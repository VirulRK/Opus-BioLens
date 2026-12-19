"""Shared OCR token structure, bounding-box overlap math, and overlap deduplication utilities."""
from __future__ import annotations

from dataclasses import dataclass
from typing import Sequence


@dataclass
class OCRToken:
    text: str
    x0: float
    y0: float
    x1: float
    y1: float
    conf: float  # 0.0 .. 1.0

    @property
    def bbox(self) -> tuple[float, float, float, float]:
        return (self.x0, self.y0, self.x1, self.y1)


def box_area(box: Sequence[float]) -> float:
    """Return positive area (clamped >= 1.0) of an [x0, y0, x1, y1] bounding box."""
    return max(1.0, float(box[2] - box[0]) * float(box[3] - box[1]))


def box_intersection_area(a: Sequence[float], b: Sequence[float]) -> float:
    """Return intersection area between two [x0, y0, x1, y1] boxes (0.0 if disjoint)."""
    ix0 = max(float(a[0]), float(b[0]))
    iy0 = max(float(a[1]), float(b[1]))
    ix1 = min(float(a[2]), float(b[2]))
    iy1 = min(float(a[3]), float(b[3]))
    if ix1 <= ix0 or iy1 <= iy0:
        return 0.0
    return (ix1 - ix0) * (iy1 - iy0)


def deduplicate_overlapping_tokens(tokens: list[OCRToken], overlap_thresh: float = 0.30) -> list[OCRToken]:
    """Ensure only ONE token box occupies a text area, prioritizing highest accuracy (confidence)."""
    if len(tokens) <= 1:
        return list(tokens)

    ranked = sorted(tokens, key=lambda t: (-t.conf, -box_area(t.bbox)))
    kept: list[OCRToken] = []
    for cand in ranked:
        c_box = cand.bbox
        c_area = box_area(c_box)
        overlaps = any(
            box_intersection_area(c_box, prev.bbox) / min(c_area, box_area(prev.bbox)) >= overlap_thresh
            for prev in kept
        )
        if not overlaps:
            kept.append(cand)

    kept.sort(key=lambda t: (round(t.y0 / 12.0), t.x0))
    return kept
