from __future__ import annotations

import io
from dataclasses import dataclass, field
from typing import Any

from PIL import Image

from app.schemas import ExtractedLine


@dataclass
class PaddleOcrOutput:
    text: str
    confidence: float
    lines: list[ExtractedLine] = field(default_factory=list)
    warnings: list[str] = field(default_factory=list)


def _sort_reading_order(lines: list[ExtractedLine]) -> list[ExtractedLine]:
    """Sorts OCR boxes top-to-bottom, then left-to-right (grouping same-row boxes)
    so multi-column lab tables read cleanly without dropping any detected text.
    """
    def sort_key(item: ExtractedLine) -> tuple[int, float]:
        if not item.bbox or len(item.bbox) < 4:
            return (0, 0.0)
        ys = [pt[1] for pt in item.bbox]
        xs = [pt[0] for pt in item.bbox]
        # Quantize Y to 14px bands so values on the same horizontal row stay together
        row_band = int(min(ys) // 14)
        return (row_band, min(xs))

    return sorted(lines, key=sort_key)


def _group_lines_to_text(sorted_lines: list[ExtractedLine]) -> str:
    """Joins lines on the same horizontal band with spacing and starts a new line per row."""
    if not sorted_lines:
        return ""
    rows: list[list[str]] = []
    current_band: int | None = None

    for item in sorted_lines:
        if item.bbox and len(item.bbox) >= 4:
            band = int(min(pt[1] for pt in item.bbox) // 14)
        else:
            band = None

        if band is None or band != current_band or not rows:
            rows.append([item.text])
            current_band = band
        else:
            rows[-1].append(item.text)

    return "\n".join("  ".join(row) for row in rows).strip()


class PaddleOcrExtractor:
    """Lazy-loaded PaddleOCR extractor compatible with both PaddleOCR 2.x and 3.x."""

    _engine: Any = None
    _init_error: str | None = None

    def __init__(self, lang: str = "en", enabled: bool = True) -> None:
        self.lang = lang
        self.enabled = enabled

    def _get_engine(self) -> Any:
        if PaddleOcrExtractor._engine is not None:
            return PaddleOcrExtractor._engine

        from paddleocr import PaddleOCR

        # Support both PaddleOCR 3.x and 2.x constructor signatures
        try:
            PaddleOcrExtractor._engine = PaddleOCR(
                use_textline_orientation=True,
                lang=self.lang,
            )
        except TypeError:
            PaddleOcrExtractor._engine = PaddleOCR(
                use_angle_cls=True,
                lang=self.lang,
                show_log=False,
            )
        return PaddleOcrExtractor._engine

    def extract_from_png_bytes(self, png_bytes: bytes) -> PaddleOcrOutput:
        if not self.enabled:
            return PaddleOcrOutput(
                text="",
                confidence=0.0,
                warnings=["PaddleOCR is disabled (ENABLE_PADDLE_OCR=false)."],
            )

        try:
            import numpy as np

            engine = self._get_engine()
        except ImportError:
            return PaddleOcrOutput(
                text="",
                confidence=0.0,
                warnings=[
                    "PaddleOCR is not installed in this Python environment. "
                    "Install with: pip install -r requirements-ocr.txt"
                ],
            )
        except Exception as exc:
            return PaddleOcrOutput(
                text="",
                confidence=0.0,
                warnings=[f"Failed to initialize PaddleOCR: {exc}"],
            )

        img = Image.open(io.BytesIO(png_bytes)).convert("RGB")
        np_img = np.array(img)

        lines: list[ExtractedLine] = []
        warnings: list[str] = []

        # Run PaddleOCR (auto-detect PaddleOCR 3.x predict() vs 2.x ocr())
        try:
            if hasattr(engine, "predict"):
                results = engine.predict(np_img)
                for res in results or []:
                    rec_texts = res.get("rec_texts", []) if isinstance(res, dict) else getattr(res, "rec_texts", [])
                    rec_scores = res.get("rec_scores", []) if isinstance(res, dict) else getattr(res, "rec_scores", [])
                    dt_polys = res.get("dt_polys", []) if isinstance(res, dict) else getattr(res, "dt_polys", [])
                    for idx, txt in enumerate(rec_texts):
                        clean_txt = str(txt).strip()
                        if not clean_txt:
                            continue
                        score = float(rec_scores[idx]) if idx < len(rec_scores) else 0.0
                        poly = dt_polys[idx].tolist() if idx < len(dt_polys) and hasattr(dt_polys[idx], "tolist") else None
                        lines.append(ExtractedLine(text=clean_txt, confidence=round(score, 4), bbox=poly))
            else:
                raw = engine.ocr(np_img, cls=True) or []
                for block in raw:
                    if not block:
                        continue
                    for entry in block:
                        if len(entry) >= 2 and isinstance(entry[1], (list, tuple)) and len(entry[1]) >= 2:
                            box, (txt, score) = entry[0], entry[1]
                            clean_txt = str(txt).strip()
                            if not clean_txt:
                                continue
                            bbox = [[float(p[0]), float(p[1])] for p in box] if box else None
                            lines.append(ExtractedLine(text=clean_txt, confidence=round(float(score), 4), bbox=bbox))
        except Exception as exc:
            warnings.append(f"PaddleOCR runtime error: {exc}")
            return PaddleOcrOutput(text="", confidence=0.0, warnings=warnings)

        sorted_lines = _sort_reading_order(lines)
        full_text = _group_lines_to_text(sorted_lines)
        avg_conf = round(sum(l.confidence for l in sorted_lines) / len(sorted_lines), 4) if sorted_lines else 0.0

        return PaddleOcrOutput(
            text=full_text,
            confidence=avg_conf,
            lines=sorted_lines,
            warnings=warnings,
        )
