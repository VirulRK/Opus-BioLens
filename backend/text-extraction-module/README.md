# BioLens — Report Ingestion & Full Text Extraction Service

Standalone FastAPI microservice + Web UI focused strictly on **Report Ingestion** (Vidath's module):
- **3 Submission Methods:** Upload **PDF**, upload **Photo** (JPG, JPEG, PNG, WEBP, HEIC/HEIF, BMP, TIFF, GIF), or capture a **Live Camera Photo** right in the browser.
- **Zero-Drop Text Extraction:**
  - **PDFs (`PyMuPDF` / `fitz`):** Extracts 100% of native text per page in visual reading order, renders scanned/sparse pages at 300 DPI for **PaddleOCR**, and optionally OCRs embedded raster images inside hybrid PDFs.
  - **Photos (`PaddleOCR`):** Fixes EXIF camera orientation, converts any major image format cleanly to RGB, gently upscales small images, runs PaddleOCR (compatible with both PaddleOCR 2.x and 3.x), and sorts boxes in reading order.
- **Presidio Handoff Ready:** Returns a standardized `presidioPayload` JSON (`fullText`, per-page `pages`, line-level `bbox` & `confidence`) and can auto-forward it to Sandun's Presidio anonymization service via `PRESIDIO_SERVICE_URL` in `.env`.
- **Azure Ready Later:** Includes `Dockerfile` and `azure/container-app.yaml` for Azure Container Apps.

## Quick Start (macOS Apple Silicon — Python 3.12)
```bash
cd BioLens-Report-Ingestion
python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
pip install -r requirements.txt
pip install -r requirements-ocr.txt
cp .env.example .env
python tests/run_tests.py
uvicorn app.main:app --reload --port 8000
```
*(If `paddlepaddle` does not resolve from PyPI, install it via Paddle's CPU index: `pip install paddlepaddle -i https://www.paddlepaddle.org.cn/packages/stable/cpu/` then `pip install paddleocr opencv-python-headless numpy`.)*

Open **`http://localhost:8000`** for the Report Ingestion UI, or **`http://localhost:8000/docs`** for Swagger API docs.

## Passing Extracted Data to Presidio (Next Stage)
Every `POST /api/v1/ingest/report` returns `presidioPayload`:
```json
{
  "reportId": "ing_...",
  "filename": "blood_report.pdf",
  "fileType": "pdf",
  "submissionMethod": "pdf_upload",
  "pageCount": 2,
  "engineUsed": "pymupdf+paddleocr",
  "overallConfidence": 0.96,
  "fullText": "...complete unredacted text from every page...",
  "pages": [ ... ]
}
```
To auto-forward every ingested report directly to Sandun's Presidio service, set `PRESIDIO_SERVICE_URL=http://<presidio-host>/api/v1/anonymize` in `.env`.
