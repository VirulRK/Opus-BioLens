#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
PY="./.venv/bin/python"

"$PY" -c "import pillow_heif, pymupdf, presidio_analyzer" 2>/dev/null || "$PY" -m pip install -r requirements.txt

export DEV_MODE=true

echo "Starting BioLens OCR + PII Service (Azure Document Intelligence + PyMuPDF) at http://localhost:8000/ui"
exec "$PY" -m uvicorn app.main:app --reload --reload-exclude ".local_cache/*" --host 127.0.0.1 --port 8000
