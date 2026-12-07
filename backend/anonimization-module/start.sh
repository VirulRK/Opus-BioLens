#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
PY="./.venv/bin/python"

# Install LiteParse (OCRia-nano-1) + HEIF dependencies once if missing
"$PY" -c "import pillow_heif, liteparse" 2>/dev/null || "$PY" -m pip install -r requirements.txt
# Pull OCRia-nano-1 ONNX weights once if not already cached (non-fatal if offline)
"$PY" -c "from liteparse import models; any(m.name=='ocria-nano' for m in models.list()) or models.pull('ocria-nano')" 2>/dev/null || true

export DEV_MODE=true

echo "Starting Medical Data Extractor (OCRia-nano-1) at http://localhost:8000/ui"
exec "$PY" -m uvicorn app.main:app --reload --reload-exclude ".local_cache/*" --host 127.0.0.1 --port 8000
