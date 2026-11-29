from __future__ import annotations

import io
import unittest
from PIL import Image
from fastapi.testclient import TestClient

from app.main import create_app
from app.schemas import ExtractedLine, PageExtraction
from app.services.image_preprocessor import ImageClarityMetrics, normalize_photo_for_ocr
from app.services.ingestion_pipeline import INGESTION_HISTORY
from app.services.quality_gate import evaluate_extraction_quality


def _make_sample_image_bytes(fmt: str = "JPEG", size: tuple[int, int] = (400, 300)) -> bytes:
    img = Image.new("RGB", size, color=(255, 255, 255))
    buf = io.BytesIO()
    img.save(buf, format=fmt)
    return buf.getvalue()


class ReportIngestionTests(unittest.TestCase):
    def setUp(self) -> None:
        INGESTION_HISTORY.clear()
        self.app = create_app()
        self.client = TestClient(self.app)

    def test_ui_and_health_endpoints(self) -> None:
        self.assertEqual(self.client.get("/").status_code, 200)
        self.assertEqual(self.client.get("/static/styles.css").status_code, 200)
        self.assertEqual(self.client.get("/static/app.js").status_code, 200)
        self.assertEqual(self.client.get("/health").json()["status"], "ok")
        ready = self.client.get("/ready").json()
        self.assertEqual(ready["status"], "ready")
        self.assertNotIn("aiFallbackEnabled", ready)

    def test_image_preprocessor_handles_major_formats_and_upscales(self) -> None:
        for fmt in ("JPEG", "PNG", "WEBP", "BMP", "TIFF", "GIF"):
            raw = _make_sample_image_bytes(fmt=fmt, size=(400, 300))
            norm = normalize_photo_for_ocr(raw, min_width_px=1000)
            self.assertTrue(norm.was_upscaled)
            self.assertGreaterEqual(norm.width, 999)
            self.assertTrue(norm.png_bytes.startswith(b"\x89PNG"))

    def test_quality_gate_rejects_blank_or_noise_even_with_high_raw_conf(self) -> None:
        page = PageExtraction(
            pageNumber=1,
            source="paddleocr",
            text="|",
            confidence=0.95,
            lineCount=1,
            lines=[ExtractedLine(text="|", confidence=0.95)],
        )
        q = evaluate_extraction_quality([page], "|")
        self.assertEqual(q.decision, "retake_required")
        self.assertFalse(q.readyForPresidio)
        self.assertEqual(q.effectiveConfidence, 0.0)

    def test_quality_gate_blocks_partially_blurry_image(self) -> None:
        text = "Fasting Blood Glucose 115 mg/dL 70 - 99\nHemoglobin 13.5 g/dL 12.0 - 16.0"
        page = PageExtraction(
            pageNumber=1,
            source="paddleocr",
            text=text,
            confidence=0.91,
            lineCount=2,
            lines=[
                ExtractedLine(text="Fasting Blood Glucose 115 mg/dL 70 - 99", confidence=0.95),
                ExtractedLine(text="Hemoglobin 13.5 g/dL 12.0 - 16.0", confidence=0.87),
            ],
        )
        blurry = ImageClarityMetrics(
            global_sharpness=80.0,
            blurry_tile_count=2,
            evaluated_tile_count=5,
            has_blurry_regions=True,
            warnings=["Localized blur detected in 2 of 5 content regions."],
        )
        q = evaluate_extraction_quality([page], text, clarity=blurry)
        self.assertEqual(q.decision, "retake_required")
        self.assertFalse(q.readyForPresidio)

    def test_quality_gate_blocks_shadowed_photo_even_with_100pct_ocr(self) -> None:
        text = "Fasting Blood Glucose 115 mg/dL 70 - 99\nHemoglobin 13.5 g/dL 12.0 - 16.0"
        page = PageExtraction(
            pageNumber=1,
            source="paddleocr",
            text=text,
            confidence=1.0,
            lineCount=2,
            lines=[
                ExtractedLine(text="Fasting Blood Glucose 115 mg/dL 70 - 99", confidence=1.0),
                ExtractedLine(text="Hemoglobin 13.5 g/dL 12.0 - 16.0", confidence=1.0),
            ],
        )
        shadowed = ImageClarityMetrics(
            global_sharpness=120.0,
            blurry_tile_count=0,
            evaluated_tile_count=9,
            has_blurry_regions=False,
            mean_brightness=82.0,
            min_tile_brightness=22.0,
            max_tile_brightness=140.0,
            shadow_tile_count=2,
            dark_pixel_ratio=0.19,
            has_shadow_or_uneven_lighting=True,
            warnings=["Shadow or uneven lighting detected (top-right, bottom-right)."],
        )
        q = evaluate_extraction_quality([page], text, clarity=shadowed)
        self.assertEqual(q.decision, "retake_required")
        self.assertFalse(q.readyForPresidio)
        self.assertLess(q.effectiveConfidence, 0.80)

    def test_quality_gate_requests_retake_on_very_low_confidence(self) -> None:
        # Very low confidence directly requests a retake (never sends raw PII to external AI)
        text = "Fasting Blood Glucose 115 mg/dL 70 - 99\nHemoglobin 13.5 g/dL 12.0 - 16.0"
        page = PageExtraction(
            pageNumber=1,
            source="paddleocr",
            text=text,
            confidence=0.38,
            lineCount=2,
            lines=[
                ExtractedLine(text="Fasting Blood Glucose 115 mg/dL 70 - 99", confidence=0.40),
                ExtractedLine(text="Hemoglobin 13.5 g/dL 12.0 - 16.0", confidence=0.36),
            ],
        )
        q = evaluate_extraction_quality([page], text)
        self.assertEqual(q.decision, "retake_required")
        self.assertFalse(q.readyForPresidio)

    def test_quality_gate_accepts_clear_complete_report(self) -> None:
        text = "Fasting Blood Glucose 115 mg/dL 70 - 99\nHemoglobin 13.5 g/dL 12.0 - 16.0"
        page = PageExtraction(
            pageNumber=1,
            source="pymupdf",
            text=text,
            confidence=1.0,
            lineCount=2,
            lines=[
                ExtractedLine(text="Fasting Blood Glucose 115 mg/dL 70 - 99", confidence=1.0),
                ExtractedLine(text="Hemoglobin 13.5 g/dL 12.0 - 16.0", confidence=1.0),
            ],
        )
        q = evaluate_extraction_quality([page], text)
        self.assertEqual(q.decision, "accepted")
        self.assertTrue(q.readyForPresidio)
        self.assertEqual(q.effectiveConfidence, 1.0)

    def test_blank_photo_blocked_from_presidio_handoff(self) -> None:
        jpg_bytes = _make_sample_image_bytes("JPEG")
        res = self.client.post(
            "/api/v1/ingest/report",
            data={"submissionMethod": "live_camera", "patientRef": "PAT-001"},
            files={"file": ("blank_capture.jpg", jpg_bytes, "image/jpeg")},
        )
        self.assertEqual(res.status_code, 200, res.text)
        body = res.json()
        self.assertEqual(body["quality"]["decision"], "retake_required")
        self.assertEqual(body["quality"]["effectiveConfidence"], 0.0)
        self.assertFalse(body["presidioPayload"]["readyForPresidio"])
        self.assertTrue(body["presidioPayload"]["needsRetake"])
        self.assertEqual(body["presidioPayload"]["fullText"], "")

    def test_unsupported_extension_rejected(self) -> None:
        res = self.client.post(
            "/api/v1/ingest/report",
            data={"submissionMethod": "photo_upload"},
            files={"file": ("malware.exe", b"1234", "application/octet-stream")},
        )
        self.assertEqual(res.status_code, 400)


if __name__ == "__main__":
    unittest.main()
