# BioLens — OCR + PII Anonymization & Report Extraction Service

Unified FastAPI backend service for laboratory report ingestion, strict photo quality gating, handwriting-free extraction, local PII privacy masking, structured biomarker extraction, and educational AI analysis.

## Pipeline Architecture

1. **Digital PDFs (`PyMuPDF` native — `app/pipeline/ingest.py`)**
   - Unlocks password-protected PDFs and extracts 100% of native printed text regardless of ink color (black, red, blue, green).
   - Renders with `annots=False` so overlaid PDF pen/ink annotations are ignored; recovers embedded raster hospital letterheads via Azure Document Intelligence (with `isHandwritten` stripped).
   - Every digital medical PDF passes the quality gate (`quality_decision: "accepted"`).
2. **Uploaded Photos & Scanned PDFs (`Azure AI Document Intelligence` — `app/pipeline/azure_doc_intel.py`, `app/pipeline/preprocess.py`)**
   - **No local OCR fallback:** strictly requires `AZURE_DOC_INTEL_ENDPOINT` and `AZURE_DOC_INTEL_KEY` (returns `503 azure_doc_intel_not_configured` if unset).
   - Runs a strict local photo quality gate first (blur, dark/shadows, overexposed/too-light, faded/low-contrast, flash glare, low resolution).
   - Sends clear photos to Azure Document Intelligence **`prebuilt-layout`**, deterministically strips **all** `isHandwritten: true` spans (handwritten notes & wet signatures), and builds pipe-separated rows from Azure's neural `tables[]` + printed lines.
   - Any photo with blurry, dark, too-light, faded, or low-confidence printed text returns `quality_decision: "retake_required"` and is blocked from AI extraction and database writes.
3. **Local PII Privacy Firewall (`app/pipeline/masker.py`)**
   - Runs Microsoft Presidio + spaCy NER + Sri Lankan lab rules + cross-page identity propagation strictly in RAM before any text leaves the server.
   - Protects clinical biomarker phrases (e.g., `LDL Cholesterol`, `Fasting Glucose`), lab names, report dates (`REPORT DATE`, `REPORTED TIME`), and all numeric values/ranges while masking patient names, NICs, DOBs, phones, doctor names, addresses, and hospital IDs (`UHID`, `REFERENCE No.`, `AHM...`).
   - Extracts only anonymized non-PII `patient_context` (`sex`, 10-year `age_bracket`) for clinical context.
4. **Structured Extraction, Analysis & Storage (`app/services/ai_service.py`, `app/db.py`)**
   - Extracts `LabOrigin` + unlimited `BiomarkerItem` entries with strict ISO `test_date_iso` and numeric `ref_min` / `ref_max` bounds for longitudinal trend graphs.
   - Persists PII-stripped records to MongoDB (with compound indexes) and caches educational AI analysis (`POST /reports/{id}/analyze`).

## Quick Start

```bash
cd backend/ocr-pii-service
cp .env.example .env   # add AZURE_DOC_INTEL_ENDPOINT and AZURE_DOC_INTEL_KEY
./start.sh
```

- **Dev Test UI:** `http://127.0.0.1:8000/ui`
- **Swagger API Docs:** `http://127.0.0.1:8000/docs`
- **Health:** `GET /health`

## Running Tests

```bash
cd backend/ocr-pii-service
./.venv/bin/pytest -v
```
