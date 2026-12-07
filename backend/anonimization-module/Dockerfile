# Medical Data Extractor — OCRia-nano-1 + Privacy Wall (Azure Container Apps)
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    DEV_MODE=false \
    PORT=8000

RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1 \
    libglib2.0-0 \
    libgomp1 \
    libheif1 \
    curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY requirements.txt ./
RUN pip install --upgrade pip && pip install -r requirements.txt && \
    python -m spacy download en_core_web_lg

COPY app ./app

RUN useradd -m -u 10001 appuser && \
    chown -R appuser:appuser /app

USER appuser

# Pre-download OCRia-nano-1 ONNX weights as appuser into /home/appuser/.cache/liteparse
RUN python -c "from liteparse import models; models.pull('ocria-nano', quiet=True)"

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=25s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
