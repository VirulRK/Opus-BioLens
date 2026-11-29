from __future__ import annotations

from pathlib import Path
from typing import Any

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles

from app.config import get_settings
from app.router import router as ingestion_router
from app.services.image_preprocessor import HEIF_SUPPORTED, SUPPORTED_IMAGE_EXTENSIONS

STATIC_DIR = Path(__file__).resolve().parent / "static"


def _check_pkg(name: str) -> bool:
    try:
        __import__(name)
        return True
    except ImportError:
        return False


def create_app() -> FastAPI:
    settings = get_settings()

    app = FastAPI(
        title=settings.app_name,
        version=settings.app_version,
        description=(
            "BioLens Report Ingestion Microservice — Accepts PDFs, uploaded photos "
            "(all major formats), and live camera captures, extracts full text via "
            "PyMuPDF + PaddleOCR, enforces a strict 2-outcome quality gate (Pass to "
            "Presidio or Retake), and never sends unredacted PII to external AI."
        ),
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origins,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    @app.get("/", include_in_schema=False)
    async def serve_ui() -> FileResponse:
        return FileResponse(STATIC_DIR / "index.html")

    if STATIC_DIR.exists():
        app.mount("/static", StaticFiles(directory=str(STATIC_DIR)), name="static")

    @app.get("/health", tags=["Health"])
    async def health() -> dict[str, str]:
        return {"status": "ok", "service": "biolens-report-ingestion", "version": settings.app_version}

    @app.get("/ready", tags=["Health"])
    async def ready() -> dict[str, Any]:
        return {
            "status": "ready",
            "pymupdfInstalled": _check_pkg("fitz"),
            "paddleocrInstalled": _check_pkg("paddleocr"),
            "heifSupported": HEIF_SUPPORTED,
            "supportedImageFormats": sorted(SUPPORTED_IMAGE_EXTENSIONS),
            "presidioForwardConfigured": bool(settings.presidio_service_url),
        }

    app.include_router(ingestion_router)
    return app


app = create_app()
