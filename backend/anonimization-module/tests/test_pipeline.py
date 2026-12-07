"""Automated verification suite for Medical Data Extractor (OCRia-nano-1 + Privacy Wall)."""
from __future__ import annotations

from unittest.mock import patch

import fitz
from fastapi.testclient import TestClient
from liteparse.types import LayoutBlock, ParsedPage, ParseResult, TextItem

from app.main import app
from app.pipeline import ocr
from app.pipeline.masker import mask_line
from app.pipeline.ocr import OCRToken, deduplicate_overlapping_tokens
from app.pipeline.orchestrator import _evaluate_retake_guard
from app.pipeline.ownership import verify_ownership
from app.schemas import PageDiagnostic, ProblemRegion, TokenBox

client = TestClient(app)


def _make_dummy_pdf(lines: list[str], password: str | None = None) -> bytes:
    doc = fitz.open()
    pg = doc.new_page(width=595, height=842)
    y = 60
    for ln in lines:
        pg.insert_text((50, y), ln)
        y += 22
    if password:
        data = doc.tobytes(
            encryption=fitz.PDF_ENCRYPT_AES_256,
            user_pw=password,
            owner_pw=password,
        )
    else:
        data = doc.tobytes()
    doc.close()
    return data


def _make_fake_lp(items: list[TextItem], blocks: list[LayoutBlock] | None = None):
    page = ParsedPage(
        page_num=1,
        width=595,
        height=842,
        text="\n".join(i.text for i in items),
        markdown="",
        text_items=items,
        blocks=blocks or [],
    )
    res = ParseResult(text=page.text, pages=[page])

    class FakeLP:
        def parse(self, _raw):
            return res

    return FakeLP()


def test_medical_digital_pdf_zero_pii_and_verified_ownership():
    pdf_bytes = _make_dummy_pdf(["ASIRI HOSPITAL", "Hemoglobin 13.5 g/dL"])
    items = [
        TextItem(text="ASIRI HOSPITAL MATARA (PVT) LTD.", x=40, y=30, width=260, height=14, confidence=0.99),
        TextItem(text="26, Esplanade Road, Uyanwatta, Matara", x=40, y=50, width=260, height=12, confidence=0.99),
        TextItem(text="Email: matara@asiri.lk | Tel: +94 41 439 0857", x=40, y=68, width=280, height=12, confidence=0.99),
        TextItem(text="Report Date: 14/03/2026", x=40, y=90, width=160, height=12, confidence=0.99),
        TextItem(text="Patient Name: MR KASUN PERERA", x=40, y=115, width=220, height=12, confidence=0.99),
        TextItem(text="Sex: Male", x=300, y=115, width=80, height=12, confidence=0.99),
        TextItem(text="NIC: 199813204567", x=40, y=135, width=160, height=12, confidence=0.99),
        TextItem(text="Hemoglobin", x=40, y=200, width=90, height=12, confidence=0.99),
        TextItem(text="13.5", x=180, y=200, width=40, height=12, confidence=0.99),
        TextItem(text="g/dL", x=250, y=200, width=40, height=12, confidence=0.99),
        TextItem(text="13.0 - 17.0", x=320, y=200, width=80, height=12, confidence=0.99),
    ]
    tbl = LayoutBlock(
        kind="table",
        text="Hemoglobin | 13.5 | g/dL | 13.0 - 17.0",
        header=["Test", "Result", "Unit", "Ref Range"],
        rows=[["Hemoglobin", "13.5", "g/dL", "13.0 - 17.0"]],
        bbox=(40, 195, 410, 220),
        text_item_indices=[7, 8, 9, 10],
    )
    with patch.object(ocr, "_ocria_blocks_instance", _make_fake_lp(items, [tbl])):
        res = client.post(
            "/reports/extract",
            files={"file": ("cbc.pdf", pdf_bytes, "application/pdf")},
            data={"user_name": "Kasun Perera", "user_nic": "199813204567", "include_previews": "true"},
        )
    assert res.status_code == 200
    body = res.json()
    assert body["ocr_engine"] == "ocria-nano-1"
    assert body["is_medical_report"] is True
    assert body["ownership"]["status"] == "verified"
    assert "ASIRI" in (body["lab_origin"]["lab_name"] or "").upper()
    assert body["lab_origin"]["email"] == "matara@asiri.lk"
    payload_text = "\n".join(r["text"] for r in body["ai_payload"]["masked_rows"])
    assert "KASUN" not in payload_text.upper()
    assert "199813204567" not in payload_text
    assert "Hemoglobin" in payload_text and "13.5" in payload_text
    assert "retake_reason" not in body["ai_payload"]
    assert "warnings" not in body["ai_payload"]


def test_password_protected_pdf_unlock():
    enc_pdf = _make_dummy_pdf(["ASIRI HOSPITAL", "Hemoglobin 13.5 g/dL"], password="secret")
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

    items = [TextItem(text="Hemoglobin 13.5 g/dL", x=40, y=60, width=180, height=12, confidence=0.99)]
    with patch.object(ocr, "_ocria_blocks_instance", _make_fake_lp(items)):
        r_ok = client.post(
            "/reports/extract",
            files={"file": ("locked.pdf", enc_pdf, "application/pdf")},
            data={"pdf_password": "secret"},
        )
    assert r_ok.status_code == 200


def test_unsupported_file_rejected():
    res = client.post("/reports/extract", files={"file": ("notes.txt", b"hello world", "text/plain")})
    assert res.status_code == 415
    assert res.json()["error"] == "unsupported_file_type"


def test_ownership_surname_collision_and_headerless():
    res_col = verify_ownership(
        ["Patient Name: MR NIMAL PERERA", "DOB: 01/01/1965"],
        user_profile={"name": "Kasun Perera", "dob": "12/05/1998"},
    )
    assert res_col.status == "mismatch_warning"

    res_none = verify_ownership(
        ["Hemoglobin 13.5 g/dL 13.0 - 17.0"],
        user_profile={"name": "Kasun Perera", "dob": "12/05/1998"},
    )
    assert res_none.status == "unverifiable_no_header"


def test_masker_no_false_positive_on_missing():
    masked, _ = mask_line("11. What is the purpose of handling missing values before model training?")
    assert "missing values" in masked
    assert "<PERSON>" not in masked


def test_preview_non_medical_gate_and_clean_payload():
    non_med_pdf = _make_dummy_pdf([
        "UNIVERSITY OF MORATUWA",
        "Faculty of Information Technology - B.Sc. (Hons)",
        "9. What is the purpose of feature scaling in machine learning?",
    ])
    prev = client.post("/reports/preview", files={"file": ("notes.pdf", non_med_pdf, "application/pdf")})
    assert prev.status_code == 200
    assert prev.json()["page_count"] == 1

    items = [
        TextItem(text="UNIVERSITY OF MORATUWA", x=50, y=60, width=200, height=12, confidence=0.99),
        TextItem(text="Faculty of Information Technology - B.Sc. (Hons)", x=50, y=82, width=300, height=12, confidence=0.99),
        TextItem(text="9. What is the purpose of feature scaling in machine learning?", x=50, y=104, width=350, height=12, confidence=0.99),
    ]
    with patch.object(ocr, "_ocria_blocks_instance", _make_fake_lp(items)):
        ext = client.post(
            "/reports/extract",
            files={"file": ("notes.pdf", non_med_pdf, "application/pdf")},
            data={"include_previews": "true"},
        )
    assert ext.status_code == 200
    body = ext.json()
    assert body["is_medical_report"] is False
    assert body["ownership"]["extracted_fields"] == {}
    assert body["lab_origin"]["lab_name"] is None
    assert "retake_reason" not in body["ai_payload"]
    assert "warnings" not in body["ai_payload"]


def test_deduplicate_and_unreadable_only_retake_guard():
    toks = [
        OCRToken("Hb", 10, 10, 60, 26, 0.62),
        OCRToken("Hb", 11, 10, 60, 26, 0.97),
    ]
    dedup = deduplicate_overlapping_tokens(toks)
    assert len(dedup) == 1 and dedup[0].conf == 0.97

    p_med = PageDiagnostic(page=1, method="ocr", width=100, height=100, tokens=[
        TokenBox(text="Hb", confidence=0.72, level="medium", bbox=[0, 0, 10, 10]),
    ])
    p_bad = PageDiagnostic(page=1, method="ocr", width=100, height=100, tokens=[
        TokenBox(text="Hb", confidence=0.98, level="high", bbox=[0, 0, 10, 10]),
    ], problem_regions=[ProblemRegion(reason="unrecognized_text_region", bbox=[20, 20, 80, 35])])
    assert _evaluate_retake_guard([p_med]) == ("accepted", None)
    assert _evaluate_retake_guard([p_bad]) == ("retake_required", "Retake recommended")
