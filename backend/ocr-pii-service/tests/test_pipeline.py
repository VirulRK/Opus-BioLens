"""Automated verification suite for BioLens OCR + PII Service (Azure Document Intelligence + PyMuPDF)."""
from __future__ import annotations

from datetime import datetime, timedelta, timezone
from unittest.mock import patch

import cv2
import httpx
import jwt
import numpy as np
import pymupdf
import pytest
from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.config import INSECURE_DEFAULT_JWT_SECRET, Settings
from app.db import ReportRepository, get_repo
from app.errors import ReportError
from app.main import app
from app.pipeline import azure_doc_intel as az_mod
from app.pipeline import ingest as ingest_mod
from app.pipeline.azure_doc_intel import parse_azure_layout_result
from app.pipeline.masker import collect_document_pii_and_context, mask_line
from app.pipeline.ocr import OCRToken, deduplicate_overlapping_tokens
from app.pipeline.orchestrator import _evaluate_retake_guard
from app.pipeline.preprocess import _to_ink_gray, assess_quality, suppress_colored_watermarks
from app.schemas import BiomarkerItem, PageDiagnostic, ProblemRegion, TokenBox
from app.services.ai_service import (
    _normalize_biomarker_dict,
    normalize_report_date_iso,
    parse_reference_bounds,
)
from app.services.blob_storage import BlobStorageService, get_blob_storage
from app.services.catalog import normalize_biomarkers

client = TestClient(app)


@pytest.fixture(autouse=True)
def _isolated_dependencies(tmp_path):
    """Isolate every test from live MongoDB Atlas and disk uploads via FastAPI DI overrides."""
    test_repo = ReportRepository(force_local=True, persist_local=False)
    test_storage = BlobStorageService(force_local=True, local_dir=tmp_path / "uploads")
    app.dependency_overrides[get_repo] = lambda: test_repo
    app.dependency_overrides[get_blob_storage] = lambda: test_storage
    try:
        yield test_repo, test_storage
    finally:
        app.dependency_overrides.clear()


def _make_dummy_pdf(
    lines: list[tuple[str, tuple[float, float, float]] | str],
    password: str | None = None,
    add_ink_annotation: bool = False,
) -> bytes:
    doc = pymupdf.open()
    pg = doc.new_page(width=595, height=842)
    y = 60
    for item in lines:
        if isinstance(item, tuple):
            ln, color = item
        else:
            ln, color = item, (0, 0, 0)
        pg.insert_text((50, y), ln, color=color)
        y += 22
    if add_ink_annotation:
        pg.add_ink_annot([[(320, 420), (360, 445), (410, 415), (455, 455)]])
    if password:
        data = doc.tobytes(
            encryption=pymupdf.PDF_ENCRYPT_AES_256,
            user_pw=password,
            owner_pw=password,
        )
    else:
        data = doc.tobytes()
    doc.close()
    return data


def _render_crisp_lab_image(width: int = 1200, height: int = 1600) -> np.ndarray:
    """Create a crisp synthetic lab report image with black, red, and blue printed text."""
    img = np.full((height, width, 3), 252, dtype=np.uint8)
    cv2.putText(img, "ASIRI HEALTH LABORATORIES", (80, 120), cv2.FONT_HERSHEY_SIMPLEX, 1.4, (190, 60, 15), 3, cv2.LINE_AA)
    cv2.putText(img, "Report Date: 14/03/2026", (80, 210), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (25, 25, 25), 2, cv2.LINE_AA)
    cv2.putText(img, "Hemoglobin        14.2   g/dL    13.0 - 17.0", (80, 340), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (25, 25, 25), 2, cv2.LINE_AA)
    cv2.putText(img, "Fasting Glucose", (80, 420), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (25, 25, 25), 2, cv2.LINE_AA)
    cv2.putText(img, "185 H", (420, 420), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (20, 20, 215), 2, cv2.LINE_AA)
    cv2.putText(img, "mg/dL   70 - 99", (560, 420), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (25, 25, 25), 2, cv2.LINE_AA)
    return img


def test_medical_digital_pdf_zero_pii_colored_text_and_always_passes_quality():
    pdf_bytes = _make_dummy_pdf(
        [
            ("ASIRI HOSPITAL MATARA (PVT) LTD.", (0.05, 0.25, 0.75)),
            ("26, Esplanade Road, Uyanwatta, Matara", (0, 0, 0)),
            ("Email: matara@asiri.lk   Tel: +94 41 439 0857", (0, 0, 0)),
            ("Report Date: 14/03/2026", (0, 0, 0)),
            ("Patient Name: MR KASUN PERERA   Sex: Male", (0, 0, 0)),
            ("NIC: 199813204567", (0, 0, 0)),
            ("Hemoglobin   13.5   g/dL   13.0 - 17.0", (0, 0, 0)),
            ("Fasting Glucose   185 H   mg/dL   70 - 99", (0.85, 0.05, 0.05)),
        ],
        add_ink_annotation=True,
    )
    res = client.post(
        "/reports/extract",
        files={"file": ("cbc.pdf", pdf_bytes, "application/pdf")},
        data={"include_previews": "true"},
    )
    assert res.status_code == 200
    body = res.json()
    assert body["ocr_engine"].startswith("pymupdf-native")
    assert body["is_medical_report"] is True
    assert body["quality_decision"] == "accepted"
    assert body["retake_reason"] is None
    assert "ownership" not in body
    assert "lab_origin" not in body
    assert body["test_date"] == "2026-03-14"
    payload_text = "\n".join(r["text"] for r in body["ai_payload"]["masked_rows"])
    assert "ASIRI HOSPITAL MATARA" in payload_text.upper()
    assert "KASUN" not in payload_text.upper()
    assert "199813204567" not in payload_text
    assert "Hemoglobin" in payload_text and "13.5" in payload_text
    assert "Fasting Glucose" in payload_text and "185" in payload_text
    assert "redaction_counts" not in body
    assert "redaction_counts" not in body["ai_payload"]
    assert "is_medical_report" not in body["ai_payload"]
    assert "has_unreadable_regions" not in body["ai_payload"]
    assert "unreadable_region_count" not in body["ai_payload"]
    assert "retake_reason" not in body["ai_payload"]
    assert "warnings" not in body["ai_payload"]


def test_photo_requires_azure_doc_intel_no_local_fallback():
    img = _render_crisp_lab_image()
    ok, png_buf = cv2.imencode(".png", img)
    assert ok
    unconfigured = Settings(azure_doc_intel_endpoint="", azure_doc_intel_key="")
    with patch.object(ingest_mod, "settings", unconfigured):
        res = client.post(
            "/reports/extract",
            files={"file": ("photo.png", png_buf.tobytes(), "image/png")},
        )
    assert res.status_code == 503
    assert res.json()["error"] == "azure_doc_intel_not_configured"


def test_colored_printed_text_preserved_on_photos_while_pastel_watermark_removed():
    img = _render_crisp_lab_image()
    cv2.rectangle(img, (80, 900), (450, 1020), (235, 210, 240), -1)

    cleaned = suppress_colored_watermarks(img)
    ink_gray = _to_ink_gray(cleaned)

    assert float(np.mean(cleaned[920:1000, 120:400])) > 250.0
    assert float(np.min(ink_gray[385:430, 415:520])) < 60.0
    assert float(np.min(ink_gray[75:130, 80:700])) < 60.0


def test_strict_photo_quality_gate_rejects_blurry_dark_too_light_and_faded():
    crisp = _render_crisp_lab_image()
    q_crisp = assess_quality(crisp, strict=True)
    assert "image_blurry" not in q_crisp.warnings
    assert "image_low_light" not in q_crisp.warnings
    assert "image_too_light" not in q_crisp.warnings
    assert "image_low_contrast" not in q_crisp.warnings

    heavy_blur = cv2.GaussianBlur(crisp, (13, 13), 4.0)
    try:
        assess_quality(heavy_blur, strict=True)
        assert False, "Expected heavy blur to raise ReportError"
    except Exception as exc:
        assert getattr(exc, "code", None) == "image_too_blurry"

    mod_blur = cv2.GaussianBlur(crisp, (5, 5), 1.6)
    q_blur = assess_quality(mod_blur, strict=True)
    assert "image_blurry" in q_blur.warnings

    dark = np.clip(crisp.astype(np.float32) * 0.38, 0, 255).astype(np.uint8)
    q_dark = assess_quality(dark, strict=True)
    assert "image_low_light" in q_dark.warnings

    washed = np.clip(240 + (crisp.astype(np.float32) - 240) * 0.30, 0, 255).astype(np.uint8)
    q_washed = assess_quality(washed, strict=True)
    assert "image_too_light" in q_washed.warnings or "image_low_contrast" in q_washed.warnings


def test_photo_azure_e2e_crisp_passes_and_blurry_retakes():
    crisp = _render_crisp_lab_image()
    ok, png_buf = cv2.imencode(".png", crisp)
    assert ok
    fake_tokens = [
        OCRToken("ASIRI", 80, 85, 220, 125, 0.99),
        OCRToken("LABORATORIES", 235, 85, 520, 125, 0.99),
        OCRToken("Hemoglobin", 80, 312, 265, 345, 0.98),
        OCRToken("14.2", 340, 312, 420, 345, 0.98),
        OCRToken("g/dL", 450, 312, 530, 345, 0.99),
    ]
    fake_rows = [
        "ASIRI HEALTH LABORATORIES",
        "Report Date: 14/03/2026",
        "Patient Name: MR. SANDUN SUDARAKA",
        "Hemoglobin | 14.2 | g/dL | 13.0 - 17.0",
    ]
    configured = Settings(
        azure_doc_intel_endpoint="https://mock.cognitiveservices.azure.com/",
        azure_doc_intel_key="mock-key",
    )
    with patch.object(ingest_mod, "settings", configured), patch.object(
        ingest_mod, "run_azure_doc_intel_on_bgr", return_value=(fake_tokens, fake_rows, 2)
    ) as mock_az:
        # 1. Crisp typed photo passes and records ignored handwriting warning
        r_ok = client.post(
            "/reports/extract",
            files={"file": ("crisp.png", png_buf.tobytes(), "image/png")},
        )
        assert r_ok.status_code == 200
        b_ok = r_ok.json()
        assert b_ok["ocr_engine"] == "azure-doc-intel"
        assert b_ok["quality_decision"] == "accepted"
        assert "handwritten_notes_ignored" in b_ok["warnings"]
        payload_txt = "\n".join(r["text"] for r in b_ok["ai_payload"]["masked_rows"])
        assert "SANDUN" not in payload_txt.upper()
        assert "Hemoglobin" in payload_txt and "14.2" in payload_txt
        assert mock_az.call_count == 1

        # 2. Blurry photo MUST short-circuit before Azure and reject for retake (zero biomarkers)
        mod_blur = cv2.GaussianBlur(crisp, (5, 5), 1.6)
        ok2, blur_buf = cv2.imencode(".png", mod_blur)
        assert ok2
        r_blur = client.post(
            "/reports/extract",
            files={"file": ("blur.png", blur_buf.tobytes(), "image/png")},
        )
        assert r_blur.status_code == 200
        b_blur = r_blur.json()
        assert b_blur["quality_decision"] == "retake_required"
        assert b_blur["biomarkers"] == []
        assert mock_az.call_count == 1


def test_password_protected_pdf_unlock():
    enc_pdf = _make_dummy_pdf(
        [
            "ASIRI HOSPITAL LABORATORIES",
            "Report Date: 14/03/2026",
            "Hemoglobin   13.5   g/dL   13.0 - 17.0",
        ],
        password="secret",
    )
    r_missing = client.post("/reports/extract", files={"file": ("locked.pdf", enc_pdf, "application/pdf")})
    assert r_missing.status_code == 401
    assert r_missing.json()["error"] == "pdf_password_required"

    r_wrong = client.post(
        "/reports/extract",
        files={"file": ("locked.pdf", enc_pdf, "application/pdf")},
        data={"pdf_password": "wrong"},
    )
    assert r_wrong.status_code == 401
    assert r_wrong.json()["error"] == "pdf_invalid_password"

    r_ok = client.post(
        "/reports/extract",
        files={"file": ("locked.pdf", enc_pdf, "application/pdf")},
        data={"pdf_password": "secret"},
    )
    assert r_ok.status_code == 200
    assert r_ok.json()["quality_decision"] == "accepted"


def test_unsupported_file_rejected():
    res = client.post("/reports/extract", files={"file": ("notes.txt", b"hello world", "text/plain")})
    assert res.status_code == 415
    assert res.json()["error"] == "unsupported_file_type"


def test_masker_no_false_positive_on_missing_and_context_extraction():
    masked = mask_line("11. What is the purpose of handling missing values before model training?")
    assert "missing values" in masked
    assert "<PERSON>" not in masked

    terms, ctx = collect_document_pii_and_context([
        "PATIENT : MR. SANDUN SUDARAKA",
        "AGE : 23 Y/M 07/05/2003",
        "NIC : 199813204567",
    ])
    assert ctx == {"sex": "Male", "age_bracket": "20-29"}
    assert ("PERSON", "SANDUN") in terms
    assert ("LK_NIC", "199813204567") in terms


def test_preview_non_medical_gate_and_clean_payload():
    non_med_pdf = _make_dummy_pdf([
        "UNIVERSITY OF MORATUWA",
        "Faculty of Information Technology - B.Sc. (Hons)",
        "9. What is the purpose of feature scaling in machine learning?",
    ])
    prev = client.post("/reports/preview", files={"file": ("notes.pdf", non_med_pdf, "application/pdf")})
    assert prev.status_code == 200
    assert prev.json()["page_count"] == 1

    ext = client.post(
        "/reports/extract",
        files={"file": ("notes.pdf", non_med_pdf, "application/pdf")},
        data={"include_previews": "true"},
    )
    assert ext.status_code == 200
    body = ext.json()
    assert body["is_medical_report"] is False
    assert "lab_origin" not in body
    assert body["test_date"] is None
    assert "retake_reason" not in body["ai_payload"]
    assert "warnings" not in body["ai_payload"]


def test_deduplicate_and_strict_retake_guard_for_photos_vs_digital_pdfs():
    toks = [
        OCRToken("Hb", 10, 10, 60, 26, 0.62),
        OCRToken("Hb", 11, 10, 60, 26, 0.97),
    ]
    dedup = deduplicate_overlapping_tokens(toks)
    assert len(dedup) == 1 and dedup[0].conf == 0.97

    p_dig = PageDiagnostic(page=1, method="digital_pdf", width=100, height=100, tokens=[
        TokenBox(text="Hb", confidence=1.0, level="high", bbox=[0, 0, 10, 10]),
    ])
    assert _evaluate_retake_guard([p_dig]) == ("accepted", None)

    p_clear = PageDiagnostic(page=1, method="ocr", width=1000, height=1400, tokens=[
        TokenBox(text="Hemoglobin", confidence=0.96, level="high", bbox=[10, 10, 120, 30]),
        TokenBox(text="14.2", confidence=0.95, level="high", bbox=[150, 10, 200, 30]),
    ])
    assert _evaluate_retake_guard([p_clear]) == ("accepted", None)

    p_low = PageDiagnostic(page=1, method="ocr", width=1000, height=1400, tokens=[
        TokenBox(text="Hb", confidence=0.72, level="medium", bbox=[0, 0, 10, 10]),
    ])
    decision, reason = _evaluate_retake_guard([p_low])
    assert decision == "retake_required" and reason is not None

    for warn in ("image_blurry", "image_low_light", "image_too_light", "image_low_contrast"):
        p_warn = PageDiagnostic(page=1, method="ocr", width=1000, height=1400, warnings=[warn], tokens=[
            TokenBox(text="Hb", confidence=0.95, level="high", bbox=[0, 0, 10, 10]),
        ])
        dec, rsn = _evaluate_retake_guard([p_warn])
        assert dec == "retake_required" and rsn is not None

    p_bad = PageDiagnostic(page=1, method="ocr", width=100, height=100, tokens=[
        TokenBox(text="Hb", confidence=0.98, level="high", bbox=[0, 0, 10, 10]),
    ], problem_regions=[ProblemRegion(reason="localized_blur", bbox=[20, 20, 80, 35])])
    dec_bad, rsn_bad = _evaluate_retake_guard([p_bad])
    assert dec_bad == "retake_required" and rsn_bad is not None


def test_digital_pdf_recovers_embedded_raster_colored_letterhead_via_azure():
    banner = np.full((180, 520, 3), 255, dtype=np.uint8)
    cv2.putText(banner, "ASIRI", (25, 110), cv2.FONT_HERSHEY_SIMPLEX, 2.2, (175, 55, 15), 5, cv2.LINE_AA)
    ok, banner_png = cv2.imencode(".png", banner)
    assert ok

    doc = pymupdf.open()
    pg = doc.new_page(width=595, height=842)
    # Place native text ABOVE the compact (<25% width) corner wordmark to test universal ink detection
    pg.insert_text((485, 18), "Page 1 of 1")
    pg.insert_image(pymupdf.Rect(20, 26, 155, 98), stream=banner_png.tobytes())
    pg.insert_text((45, 220), "Report Date: 05/06/2026")
    pg.insert_text((45, 245), "Patient Name: MR. SANDUN SUDARAKA")
    pg.insert_text((45, 290), "Hemoglobin   14.2   g/dL   13.0 - 17.0")
    pg.add_ink_annot([[(320, 360), (390, 390), (450, 355)]])
    pdf_bytes = doc.tobytes()
    doc.close()

    banner_toks = [
        OCRToken("Asiri", 40, 40, 120, 75, 0.99),
        OCRToken("Laboratories", 130, 40, 320, 75, 0.99),
        OCRToken("prlab@asiri.lk", 40, 120, 220, 145, 0.99),
    ]
    configured = Settings(
        azure_doc_intel_endpoint="https://mock.cognitiveservices.azure.com/",
        azure_doc_intel_key="mock-key",
    )
    with patch.object(ingest_mod, "settings", configured), patch.object(
        ingest_mod, "run_azure_doc_intel_on_bgr", return_value=(banner_toks, [], 0)
    ):
        res = client.post(
            "/reports/extract",
            files={"file": ("asiri_cbc.pdf", pdf_bytes, "application/pdf")},
            data={"include_previews": "true"},
        )
    assert res.status_code == 200
    body = res.json()
    assert body["quality_decision"] == "accepted"
    assert body["ocr_engine"] == "pymupdf-native+azure"
    assert body["test_date"] == "2026-06-05"
    payload_text = "\n".join(r["text"] for r in body["ai_payload"]["masked_rows"])
    assert "Asiri Laboratories" in payload_text
    assert "<EMAIL_ADDRESS>" in payload_text and "prlab@asiri.lk" not in payload_text
    assert "Hemoglobin" in payload_text and "14.2" in payload_text
    assert "SANDUN" not in payload_text.upper()


def test_asiri_real_world_pii_masking_and_one_sided_ranges():
    row_ref = mask_line("REFERENCE No. | : | 04 0248 05/06/26")
    assert "0248" not in row_ref and "<PATIENT_ID>" in row_ref

    row_code = mask_line("REPORT DATE & TIME | : | 05/06/2026 19:10 | AHM2300385 / ahm0996")
    assert "AHM2300385" not in row_code and "ahm0996" not in row_code
    assert "05/06/2026" in row_code

    row_age_dob = mask_line("SAMPLE DATE & TIME | : | 05/06/2026 16:54 | AGE | : | 23 Y/M | 07/05/2003")
    assert "07/05/2003" not in row_age_dob and "<DOB>" in row_age_dob
    assert "05/06/2026" in row_age_dob

    row_caps = mask_line("MR. SANDUN SUDARAKA .")
    assert "SANDUN" not in row_caps.upper() and "SUDARAKA" not in row_caps.upper()

    row_phone = mask_line("Mobile: +94 77 123 4567")
    assert "123 4567" not in row_phone and "<PHONE_NUMBER>" in row_phone

    row_bio = mask_line("HbA1c | 6.1 | % | < 5.7 | Vitamin B12 | 420 | pg/mL")
    assert "HbA1c" in row_bio and "B12" in row_bio and "6.1" in row_bio

    pdf_bytes = _make_dummy_pdf([
        "ASIRI LABORATORIES",
        "Report Date: 14/03/2026",
        "Patient Name: MR. SANDUN SUDARAKA",
        "LDL Cholesterol   155   mg/dL   < 130",
        "HDL Cholesterol   35   mg/dL   >= 40",
    ])
    res = client.post(
        "/reports/extract",
        files={"file": ("lipid.pdf", pdf_bytes, "application/pdf")},
        data={"include_previews": "true", "auto_save": "true"},
    )
    assert res.status_code == 200
    body = res.json()
    by_name = {b["name"]: b for b in body["biomarkers"]}
    assert by_name["LDL Cholesterol"]["ref_max"] == 130.0
    assert by_name["LDL Cholesterol"]["status"] == "high"
    assert by_name["LDL Cholesterol"]["previous_value"] is None
    assert by_name["HDL Cholesterol"]["ref_min"] == 40.0
    assert by_name["HDL Cholesterol"]["status"] == "low"
    assert by_name["HDL Cholesterol"]["previous_value"] is None

    saved_id = body["saved_id"]
    assert saved_id
    snap = client.get(f"/reports/{saved_id}/snapshot").json()
    assert snap["raw_rows"] == []
    assert "ownership" not in snap
    for pg in snap["pages"]:
        assert all(t["text"] == "" for t in pg["tokens"])
    client.delete(f"/reports/{saved_id}")


def test_azure_doc_intel_strips_handwriting_and_reconstructs_neural_tables():
    content = (
        "ASIRI LABORATORIES\n"
        "Report Date: 14/03/2026\n"
        "Fasting Glucose 185 mg/dL H 70 - 99\n"
        "Repeat in 2 wks\n"
        "D. N. Senanayake"
    )
    hw_note_off = content.index("Repeat in 2 wks")
    hw_sig_off = content.index("D. N. Senanayake")

    def _word(tok: str, x: float, y: float, conf: float = 0.99):
        off = content.index(tok)
        return {
            "content": tok,
            "confidence": conf,
            "span": {"offset": off, "length": len(tok)},
            "polygon": [x, y, x + 60, y, x + 60, y + 20, x, y + 20],
        }

    analyze_result = {
        "content": content,
        "styles": [
            {
                "isHandwritten": True,
                "confidence": 0.96,
                "spans": [
                    {"offset": hw_note_off, "length": len("Repeat in 2 wks")},
                    {"offset": hw_sig_off, "length": len("D. N. Senanayake")},
                ],
            }
        ],
        "pages": [
            {
                "pageNumber": 1,
                "width": 1200,
                "height": 1600,
                "unit": "pixel",
                "words": [
                    _word("ASIRI", 80, 60),
                    _word("LABORATORIES", 160, 60),
                    _word("Fasting", 80, 300),
                    _word("Glucose", 160, 300),
                    _word("185", 400, 300),
                    _word("mg/dL", 500, 300),
                    _word("H", 620, 300),
                    _word("70 - 99", 720, 300),
                    _word("Repeat", 800, 500, conf=0.88),
                    _word("Senanayake", 100, 1320, conf=0.81),
                ],
                "lines": [
                    {
                        "content": "ASIRI LABORATORIES",
                        "polygon": [80, 60, 400, 60, 400, 85, 80, 85],
                        "spans": [{"offset": content.index("ASIRI LABORATORIES"), "length": len("ASIRI LABORATORIES")}],
                    },
                    {
                        "content": "Report Date: 14/03/2026",
                        "polygon": [80, 140, 350, 140, 350, 165, 80, 165],
                        "spans": [{"offset": content.index("Report Date: 14/03/2026"), "length": len("Report Date: 14/03/2026")}],
                    },
                    {
                        "content": "Repeat in 2 wks",
                        "polygon": [800, 500, 980, 500, 980, 525, 800, 525],
                        "spans": [{"offset": hw_note_off, "length": len("Repeat in 2 wks")}],
                    },
                    {
                        "content": "D. N. Senanayake",
                        "polygon": [100, 1320, 290, 1320, 290, 1345, 100, 1345],
                        "spans": [{"offset": hw_sig_off, "length": len("D. N. Senanayake")}],
                    },
                ],
            }
        ],
        "tables": [
            {
                "rowCount": 1,
                "columnCount": 5,
                "cells": [
                    {"rowIndex": 0, "columnIndex": 0, "content": "Fasting Glucose", "boundingRegions": [{"polygon": [80, 300, 250, 300, 250, 320, 80, 320]}], "spans": [{"offset": content.index("Fasting Glucose"), "length": len("Fasting Glucose")}]},
                    {"rowIndex": 0, "columnIndex": 1, "content": "185", "boundingRegions": [{"polygon": [400, 300, 450, 300, 450, 320, 400, 320]}], "spans": [{"offset": content.index("185"), "length": 3}]},
                    {"rowIndex": 0, "columnIndex": 2, "content": "mg/dL", "boundingRegions": [{"polygon": [500, 300, 570, 300, 570, 320, 500, 320]}], "spans": [{"offset": content.index("mg/dL"), "length": 5}]},
                    {"rowIndex": 0, "columnIndex": 3, "content": "H", "boundingRegions": [{"polygon": [620, 300, 645, 300, 645, 320, 620, 320]}], "spans": [{"offset": content.index("H", content.index("mg/dL")), "length": 1}]},
                    {"rowIndex": 0, "columnIndex": 4, "content": "70 - 99", "boundingRegions": [{"polygon": [720, 300, 820, 300, 820, 320, 720, 320]}], "spans": [{"offset": content.index("70 - 99"), "length": 7}]},
                ],
            }
        ],
    }

    tokens, rows, hw_dropped = parse_azure_layout_result(analyze_result, target_w=1200, target_h=1600)
    tok_texts = {t.text for t in tokens}
    assert hw_dropped == 2
    assert "Repeat" not in tok_texts
    assert "Senanayake" not in tok_texts
    assert {"ASIRI", "LABORATORIES", "Fasting", "Glucose", "185", "mg/dL", "H", "70 - 99"}.issubset(tok_texts)
    assert rows == [
        "ASIRI LABORATORIES",
        "Report Date: 14/03/2026",
        "Fasting Glucose | 185 | mg/dL | H | 70 - 99",
    ]


def test_reference_bounds_and_iso_date_helpers():
    assert parse_reference_bounds("70 - 99") == (70.0, 99.0)
    assert parse_reference_bounds("< 130") == (None, 130.0)
    assert parse_reference_bounds(">= 40") == (40.0, None)
    assert normalize_report_date_iso("14/03/2026") == "2026-03-14"
    assert normalize_report_date_iso("14 Oct 2026") == "2026-10-14"
    assert normalize_report_date_iso("27 Oct 2025") == "2025-10-27"

def test_normalize_biomarker_dict_handles_llm_variants():
    b_high = _normalize_biomarker_dict({
        "name": "Fasting Glucose",
        "value_raw": 118,
        "value_numeric": "118.0",
        "operator": "approx",
        "unit": "mg/dL",
        "reference_range": "70 - 99",
        "status": "High",
        "issues": None,
    })
    assert b_high is not None
    assert b_high["value_raw"] == "118"
    assert b_high["value_numeric"] == 118.0
    assert b_high["operator"] is None
    assert b_high["status"] == "high"
    assert b_high["issues"] == []

    b_none = _normalize_biomarker_dict({
        "name": "TSH",
        "value_raw": "4.474",
        "status": None,
        "issues": "borderline",
    })
    assert b_none is not None
    assert b_none["status"] == "unknown"
    assert b_none["issues"] == ["borderline"]

    assert _normalize_biomarker_dict({"name": "", "value_raw": "12"}) is None


def test_confirm_and_analyze_report_schema_and_cache():
    confirm_payload = {
        "report_hash": "test-hash-analyze-001",
        "test_date": "07/10/2025",
        "biomarkers": [
            {
                "name": "Fasting Glucose",
                "value_raw": "118",
                "value_numeric": 118.0,
                "unit": "mg/dL",
                "reference_range": "74 - 106",
                "status": "high",
            },
            {
                "name": "Hemoglobin",
                "value_raw": "14.2",
                "value_numeric": 14.2,
                "unit": "g/dL",
                "reference_range": "13.0 - 17.0",
                "status": "normal",
            },
        ],
        "patient_context": {"sex": "Male"},
    }
    res_confirm = client.post("/reports/confirm", json=confirm_payload)
    assert res_confirm.status_code == 200
    saved = res_confirm.json()
    report_id = saved["id"]

    res_a1 = client.post(f"/reports/{report_id}/analyze")
    assert res_a1.status_code == 200
    a1 = res_a1.json()
    assert a1["report_id"] == report_id
    assert a1["cached"] is False
    assert a1["report_type"]
    assert a1["test_date"] == "2025-10-07"
    assert len(a1["biomarkers"]) == 2
    details = a1["analysis"]
    assert details["urgency"] == "moderate"
    assert len(details["out_of_range_explanations"]) == 1
    assert details["out_of_range_explanations"][0]["name"] == "Fasting Glucose"
    assert len(details["personalized_suggestions"]) >= 1
    assert "educational purposes only" in details["disclaimer"].lower()

    res_a2 = client.post(f"/reports/{report_id}/analyze")
    assert res_a2.status_code == 200
    assert res_a2.json()["cached"] is True

    client.delete(f"/reports/{report_id}")


def test_azure_doc_intel_retries_http_429_on_post_and_polling(monkeypatch):
    monkeypatch.setattr(
        az_mod,
        "settings",
        Settings(
            azure_doc_intel_endpoint="https://mock.cognitiveservices.azure.com/",
            azure_doc_intel_key="mock-key",
        ),
    )
    monkeypatch.setattr(az_mod, "_MIN_REQUEST_GAP_S", 0.0)
    monkeypatch.setattr(az_mod, "_POLL_INTERVAL_S", 0.0)
    monkeypatch.setattr(az_mod.time, "sleep", lambda _s: None)

    post_calls = 0
    get_calls = 0

    class FakeClient:
        def __init__(self, *_args, **_kwargs):
            pass

        def __enter__(self):
            return self

        def __exit__(self, *_args):
            return False

        def post(self, _url, **_kwargs):
            nonlocal post_calls
            post_calls += 1
            if post_calls == 1:
                return httpx.Response(429, headers={"Retry-After": "1"})
            return httpx.Response(202, headers={"Operation-Location": "https://mock.azure.com/op/1"})

        def get(self, _url, **_kwargs):
            nonlocal get_calls
            get_calls += 1
            if get_calls == 1:
                return httpx.Response(429, headers={"Retry-After": "1"})
            if get_calls == 2:
                return httpx.Response(200, json={"status": "running"})
            return httpx.Response(
                200,
                json={
                    "status": "succeeded",
                    "analyzeResult": {
                        "content": "ASIRI",
                        "pages": [
                            {
                                "pageNumber": 1,
                                "width": 200,
                                "height": 100,
                                "words": [
                                    {
                                        "content": "ASIRI",
                                        "confidence": 0.99,
                                        "polygon": [10, 10, 80, 10, 80, 30, 10, 30],
                                    }
                                ],
                                "lines": [
                                    {
                                        "content": "ASIRI",
                                        "polygon": [10, 10, 80, 10, 80, 30, 10, 30],
                                        "spans": [{"offset": 0, "length": 5}],
                                    }
                                ],
                            }
                        ],
                    },
                },
            )

    monkeypatch.setattr(az_mod.httpx, "Client", FakeClient)
    dummy_bgr = np.full((100, 200, 3), 255, dtype=np.uint8)
    tokens, rows, hw = az_mod.run_azure_doc_intel_on_bgr(dummy_bgr)
    assert post_calls == 2
    assert get_calls == 3
    assert [t.text for t in tokens] == ["ASIRI"]
    assert rows == ["ASIRI"]
    assert hw == 0


def test_small_print_doctor_footer_and_cross_page_doctor_masking():
    from app.pipeline.rows import build_rows

    # Large normal body tokens (height=24) + tiny stacked 2-line footer (height=8, 10px apart)
    toks = [
        OCRToken("HAEMOGLOBIN", 50, 200, 200, 224, 1.0),
        OCRToken("11.6", 350, 200, 410, 224, 1.0),
        OCRToken("g/dL", 460, 200, 520, 224, 1.0),
        OCRToken("DR.", 20, 900, 42, 908, 1.0),
        OCRToken("CHAMPIKA", 46, 900, 110, 908, 1.0),
        OCRToken("GAMAGE", 114, 900, 170, 908, 1.0),
        OCRToken("DR.", 260, 900, 282, 908, 1.0),
        OCRToken("CARMALITA", 286, 900, 360, 908, 1.0),
        OCRToken("SENARATH", 364, 900, 430, 908, 1.0),
        OCRToken("MBBS,", 20, 910, 62, 918, 1.0),
        OCRToken("D.PATH.M.D", 66, 910, 145, 918, 1.0),
        OCRToken("MBBS.MD", 260, 910, 320, 918, 1.0),
    ]
    rows = build_rows(toks, page=1, page_width=1000, is_digital=True)
    row_texts = [r.text for r in rows]
    assert any("DR. CHAMPIKA GAMAGE | DR. CARMALITA SENARATH" in t for t in row_texts)
    assert any("MBBS, D.PATH.M.D | MBBS.MD" in t for t in row_texts)

    footer_names = (
        "DR. CHAMPIKA GAMAGE | DR. CARMALITA SENARATH | "
        "DR. A. A. DEEPIKA PRIYANTHI | DR. N. G. WITHANA PATHIRANA"
    )
    masked_names = mask_line(footer_names)
    for leaked in ("CHAMPIKA", "GAMAGE", "CARMALITA", "SENARATH", "DEEPIKA", "PRIYANTHI", "WITHANA", "PATHIRANA"):
        assert leaked not in masked_names.upper()
    assert masked_names.count("<DOCTOR>") == 4

    specialties = "CONSULTANT HAEMATOLOGIST | CONSULTANT HISTOPATHOLOGIST | CONSULTANT CLINICAL MICROBIOLOGIST"
    masked_specs = mask_line(specialties)
    assert "<DOCTOR>" not in masked_specs
    assert "CONSULTANT HAEMATOLOGIST" in masked_specs

    extra_terms, _ = collect_document_pii_and_context([footer_names])
    assert ("DOCTOR", "GAMAGE") in extra_terms
    assert ("DOCTOR", "SENARATH") in extra_terms
    assert "<DOCTOR>" in mask_line("Signed by GAMAGE", extra_pii_terms=extra_terms)


def test_duplicate_report_detected_and_not_saved_twice():
    r = ReportRepository(force_local=True, persist_local=False)

    uid = "test-dup-user"
    h = "abc123hash"
    assert r.get_by_hash(uid, h) is None
    assert r.has_hash(uid, h) is False

    saved = r.save(uid, {"filename": "lab.pdf", "report_hash": h})
    found = r.get_by_hash(uid, h)
    assert found is not None
    assert found["id"] == saved["id"]
    assert r.has_hash(uid, h) is True
    assert r.has_hash("other-user", h) is False


def test_auth_jwt_validation_exp_required_and_prod_security():
    prod_settings = Settings(dev_mode=False, jwt_secret="super-strong-prod-secret-key-2026")
    insecure_prod = Settings(dev_mode=False, jwt_secret=INSECURE_DEFAULT_JWT_SECRET)
    dev_settings = Settings(dev_mode=True, jwt_secret="")

    # DEV_MODE fallback allows omitted Authorization header
    with patch("app.auth.settings", dev_settings):
        assert get_current_user_id(None) == "dev-local-user"

    # Production mode blocks missing or malformed header
    with patch("app.auth.settings", prod_settings):
        with pytest.raises(ReportError) as exc_missing:
            get_current_user_id(None)
        assert exc_missing.value.status_code == 401
        assert exc_missing.value.code == "unauthorized"

        with pytest.raises(ReportError) as exc_bad_fmt:
            get_current_user_id("Basic abc123")
        assert exc_bad_fmt.value.status_code == 401

        # Token without exp claim must be rejected
        no_exp_token = jwt.encode({"sub": "user-123"}, prod_settings.jwt_secret, algorithm="HS256")
        with pytest.raises(ReportError) as exc_no_exp:
            get_current_user_id(f"Bearer {no_exp_token}")
        assert exc_no_exp.value.status_code == 401
        assert exc_no_exp.value.code == "invalid_token"

        # Expired token must be rejected
        expired_token = jwt.encode(
            {"sub": "user-123", "exp": datetime.now(timezone.utc) - timedelta(minutes=5)},
            prod_settings.jwt_secret,
            algorithm="HS256",
        )
        with pytest.raises(ReportError) as exc_expired:
            get_current_user_id(f"Bearer {expired_token}")
        assert exc_expired.value.status_code == 401

        # Valid token with exp claim succeeds
        valid_token = jwt.encode(
            {"sub": "user-42", "exp": datetime.now(timezone.utc) + timedelta(minutes=30)},
            prod_settings.jwt_secret,
            algorithm="HS256",
        )
        assert get_current_user_id(f"Bearer {valid_token}") == "user-42"

    # Insecure default secret in prod must raise 503 auth_misconfigured
    with patch("app.auth.settings", insecure_prod):
        tok = jwt.encode(
            {"sub": "user-42", "exp": datetime.now(timezone.utc) + timedelta(minutes=30)},
            INSECURE_DEFAULT_JWT_SECRET,
            algorithm="HS256",
        )
        with pytest.raises(ReportError) as exc_misconf:
            get_current_user_id(f"Bearer {tok}")
        assert exc_misconf.value.status_code == 503
        assert exc_misconf.value.code == "auth_misconfigured"


def test_oversized_upload_rejected_with_413():
    tiny_settings = Settings(dev_mode=True, max_file_mb=1)
    oversized = b"%PDF-1.4\n" + (b"0" * (1024 * 1024 + 512))
    with patch("app.routers.reports.settings", tiny_settings), patch("app.auth.settings", tiny_settings):
        r = client.post("/reports/preview", files={"file": ("huge.pdf", oversized, "application/pdf")})
    assert r.status_code == 413
    assert r.json()["error"] == "file_too_large"


def test_catalog_normalization_unit_conversion_trends_and_soft_delete():
    # Verify unit conversion mmol/L -> mg/dL via catalog
    normalized = normalize_biomarkers(
        [BiomarkerItem(name="FBS", value_raw="6.0", value_numeric=6.0, unit="mmol/L")]
    )
    assert normalized[0].canonical_key == "fasting_glucose"
    assert normalized[0].loinc_code == "1558-6"
    assert normalized[0].canonical_unit == "mg/dL"
    assert normalized[0].canonical_value == pytest.approx(108.109, rel=1e-3)
    assert normalized[0].status == "high"
    assert normalized[0].is_high is True

    # Confirm 2 dated reports via REST API and verify trends + search + edit + soft-delete cascade
    dev_settings = Settings(dev_mode=True)
    with patch("app.auth.settings", dev_settings), patch("app.routers.reports.settings", dev_settings):
        r1 = client.post(
            "/reports/confirm",
            json={
                "report_hash": "hash-oct",
                "profile_id": "prof-01",
                "title": "October Metabolic Panel",
                "source": "Lab Delivered",
                "test_date": "2026-10-14",
                "biomarkers": [
                    {"name": "FBS", "value_raw": "115", "value_numeric": 115.0, "unit": "mg/dL"},
                ],
            },
        )
        assert r1.status_code == 200
        id1 = r1.json()["id"]

        r2 = client.post(
            "/reports/confirm",
            json={
                "report_hash": "hash-nov",
                "profile_id": "prof-01",
                "title": "November Follow-Up",
                "source": "Manual Upload",
                "test_date": "2026-11-20",
                "biomarkers": [
                    {"name": "Fasting Blood Sugar", "value_raw": "102", "value_numeric": 102.0, "unit": "mg/dL"},
                ],
            },
        )
        assert r2.status_code == 200
        id2 = r2.json()["id"]

        # Filter & search
        r_lab = client.get("/reports", params={"profile_id": "prof-01", "filter_by": "lab_delivered"})
        assert r_lab.status_code == 200
        assert [row["id"] for row in r_lab.json()] == [id1]

        r_search = client.get("/reports", params={"profile_id": "prof-01", "search": "Follow-Up"})
        assert [row["id"] for row in r_search.json()] == [id2]

        # Trend endpoint
        r_trend = client.get("/reports/trends/fasting_glucose", params={"profile_id": "prof-01"})
        assert r_trend.status_code == 200
        trend = r_trend.json()
        assert trend["has_minimum_data_points"] is True
        assert trend["direction"] == "decreasing"
        assert [p["value"] for p in trend["points"]] == [115.0, 102.0]

        # PATCH edits biomarkers and re-syncs observations
        r_patch = client.patch(
            f"/reports/{id2}",
            json={
                "title": "November Updated",
                "biomarkers": [
                    {"name": "Fasting Glucose", "value_raw": "95", "value_numeric": 95.0, "unit": "mg/dL"},
                ],
            },
        )
        assert r_patch.status_code == 200
        assert r_patch.json()["title"] == "November Updated"

        r_trend_after = client.get("/reports/trends/fasting_glucose", params={"profile_id": "prof-01"})
        assert [p["value"] for p in r_trend_after.json()["points"]] == [115.0, 95.0]

        # Soft delete cascades to observations
        r_del = client.delete(f"/reports/{id2}")
        assert r_del.status_code == 200
        r_trend_del = client.get("/reports/trends/fasting_glucose", params={"profile_id": "prof-01"})
        assert r_trend_del.json()["has_minimum_data_points"] is False
        assert len(r_trend_del.json()["points"]) == 1


def test_blob_storage_local_fallback_roundtrip(tmp_path):
    storage = BlobStorageService(force_local=True, local_dir=tmp_path / "blobs")
    meta = storage.upload_file("user-1", "rep-99", "asiri_report.pdf", "pdf", b"%PDF-1.4 sample")
    assert meta["storage_backend"] == "local_cache"
    assert storage.download_file("rep-99", meta["blob_name"]) == b"%PDF-1.4 sample"
    storage.delete_file("rep-99", meta["blob_name"])
    assert storage.download_file("rep-99", meta["blob_name"]) is None
