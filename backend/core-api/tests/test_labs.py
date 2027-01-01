"""Unit and API tests for the Lab Admin Portal & Report Delivery routes (Owner: 244002F)."""
from __future__ import annotations

from unittest.mock import AsyncMock, MagicMock, patch

import pytest
from fastapi.testclient import TestClient

from app.config import Settings, get_settings
from app.main import app
from app.services.lab_repository import LabRepository, get_lab_repository

TEST_SETTINGS = Settings(
    dev_mode=True,
    mongo_uri="",
    ocr_pii_service_url="http://ocr-test.local",
)


@pytest.fixture(autouse=True)
def _isolated_lab_deps():
    repo = LabRepository(settings=TEST_SETTINGS, db=None)
    app.dependency_overrides[get_lab_repository] = lambda: repo
    app.dependency_overrides[get_settings] = lambda: TEST_SETTINGS
    try:
        yield repo
    finally:
        app.dependency_overrides.clear()


client = TestClient(app)


def test_lab_status_and_branch_profile_roundtrip():
    r_status = client.get("/api/v1/labs/status")
    assert r_status.status_code == 200
    assert r_status.json()["status"] == "ready"

    r_me = client.get("/api/v1/labs/me")
    assert r_me.status_code == 200
    assert r_me.json()["lab_name"] == "Asiri Health Laboratories"

    r_patch = client.patch(
        "/api/v1/labs/me",
        json={"branch_name": "Kandy City Diagnostics", "phone": "+94 81 220 1100"},
    )
    assert r_patch.status_code == 200
    assert r_patch.json()["branch_name"] == "Kandy City Diagnostics"
    assert r_patch.json()["phone"] == "+94 81 220 1100"


def test_patient_lookup_matches_mobile_number_formats():
    # Local 07x format without spaces
    r_local = client.get("/api/v1/labs/patients/lookup", params={"q": "0774128890"})
    assert r_local.status_code == 200
    rows = r_local.json()
    assert len(rows) == 1
    assert rows[0]["profile_id"] == "prof_sample_001"
    assert rows[0]["mobile_number"] == "077 412 8890"

    # International +94 format matches the exact same patient
    r_intl = client.get("/api/v1/labs/patients/lookup", params={"q": "+94 77 412 8890"})
    assert r_intl.status_code == 200
    assert len(r_intl.json()) == 1
    assert r_intl.json()[0]["profile_id"] == "prof_sample_001"


def test_push_delivery_dashboard_stats_and_filtering():
    # Delivering with an invalid mobile number must be rejected with 422
    r_bad_phone = client.post(
        "/api/v1/labs/deliveries",
        json={
            "target_user_id": "user_sample_001",
            "target_profile_id": "prof_sample_001",
            "patient_mobile": "12345",
            "report_title": "Bad Phone Report",
            "test_date": "2027-01-01",
            "status": "delivered",
            "biomarkers": [],
        },
    )
    assert r_bad_phone.status_code == 422

    # Delivering with zero biomarkers must be rejected with 422
    r_bad = client.post(
        "/api/v1/labs/deliveries",
        json={
            "target_user_id": "user_sample_001",
            "target_profile_id": "prof_sample_001",
            "patient_mobile": "077 412 8890",
            "patient_name": "Vidath Abeywardena",
            "report_title": "Empty Report",
            "test_date": "2027-01-01",
            "status": "delivered",
            "biomarkers": [],
        },
    )
    assert r_bad.status_code == 422
    assert r_bad.json()["error"] == "missing_biomarkers"

    # Valid verified delivery computes abnormal_count and status automatically
    r_ok = client.post(
        "/api/v1/labs/deliveries",
        json={
            "target_user_id": "user_sample_001",
            "target_profile_id": "prof_sample_001",
            "patient_mobile": "077 412 8890",
            "patient_name": "Vidath Abeywardena",
            "report_title": "Fasting Glycemic & Lipid Panel",
            "test_date": "2027-01-01",
            "filename": "asiri_glycemic.pdf",
            "report_hash": "hash_lab_001",
            "status": "delivered",
            "biomarkers": [
                {
                    "canonical_key": "fasting_glucose",
                    "name": "Fasting Blood Glucose",
                    "value_raw": "116",
                    "value_numeric": 116.0,
                    "unit": "mg/dL",
                    "ref_min": 70.0,
                    "ref_max": 99.0,
                    "reference_range": "70 - 99",
                },
                {
                    "canonical_key": "hemoglobin",
                    "name": "Hemoglobin (Hb)",
                    "value_raw": "14.4",
                    "value_numeric": 14.4,
                    "unit": "g/dL",
                    "ref_min": 12.0,
                    "ref_max": 17.5,
                    "reference_range": "12.0 - 17.5",
                },
            ],
        },
    )
    assert r_ok.status_code == 200
    body = r_ok.json()
    assert body["patient_mobile"] == "077 412 8890"
    assert body["biomarker_count"] == 2
    assert body["abnormal_count"] == 1
    assert body["biomarkers"][0]["status"] == "high"
    assert body["biomarkers"][1]["status"] == "normal"

    # Log a failed/retake attempt as well
    r_retake = client.post(
        "/api/v1/labs/deliveries",
        json={
            "target_user_id": "user_sample_002",
            "target_profile_id": "prof_sample_002",
            "patient_mobile": "071 584 2219",
            "patient_name": "Kamala Perera",
            "report_title": "Blurry Scan Attempt",
            "test_date": "2027-01-01",
            "filename": "blurry.jpg",
            "status": "retake_required",
            "notes": "Photo too dark",
        },
    )
    assert r_retake.status_code == 200

    # List & verify dashboard stats
    r_list = client.get("/api/v1/labs/deliveries")
    assert r_list.status_code == 200
    data = r_list.json()
    assert data["stats"]["total_verified"] == 1
    assert data["stats"]["needs_retake_or_failed"] == 1
    assert data["stats"]["success_rate_pct"] == 50.0
    assert len(data["deliveries"]) == 2

    # Filter by status=delivered and mobile number search (without spaces)
    r_filtered = client.get(
        "/api/v1/labs/deliveries",
        params={"status": "delivered", "search": "077412"},
    )
    assert r_filtered.status_code == 200
    assert len(r_filtered.json()["deliveries"]) == 1


def test_extract_preview_forwards_to_ocr_pii_service():
    fake_resp = MagicMock()
    fake_resp.status_code = 200
    fake_resp.json.return_value = {
        "filename": "cbc.pdf",
        "report_hash": "sha256_demo",
        "title": "Complete Blood Count",
        "test_date": "2027-01-01",
        "is_medical_report": True,
        "quality_decision": "accepted",
        "ocr_engine": "pymupdf",
        "biomarkers": [
            {
                "canonical_key": "hemoglobin",
                "name": "Hemoglobin (Hb)",
                "value_raw": "14.8",
                "value_numeric": 14.8,
                "unit": "g/dL",
                "ref_min": 12.0,
                "ref_max": 17.5,
                "reference_range": "12.0 - 17.5",
                "status": "normal",
            }
        ],
        "warnings": [],
    }
    mock_client = AsyncMock()
    mock_client.post.return_value = fake_resp
    mock_client.__aenter__.return_value = mock_client
    mock_client.__aexit__.return_value = False

    with patch("app.services.lab_service.httpx.AsyncClient", return_value=mock_client):
        r = client.post(
            "/api/v1/labs/extract-preview",
            files={"file": ("cbc.pdf", b"%PDF-1.4 dummy", "application/pdf")},
        )
    assert r.status_code == 200
    preview = r.json()
    assert preview["quality_decision"] == "accepted"
    assert preview["biomarkers"][0]["canonical_key"] == "hemoglobin"
