"""FastAPI application entrypoint for BioLens v2."""
from __future__ import annotations

from contextlib import asynccontextmanager
from pathlib import Path

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse, JSONResponse

from app.config import settings
from app.db import repo
from app.errors import ReportError
from app.pipeline.azure_doc_intel import close_azure_http_client
from app.pipeline.masker import warm_up_masker
from app.routers import reports
from app.services.ai_service import close_ai_http_client

STATIC_DIR = Path(__file__).parent / "static"
_service_ready = False


@asynccontextmanager
async def lifespan(_app: FastAPI):
    global _service_ready
    warm_up_masker()
    _service_ready = True
    yield
    _service_ready = False
    close_azure_http_client()
    await close_ai_http_client()


app = FastAPI(title="Medical Data Extractor API", version="2.0.0", lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type"],
)


@app.exception_handler(ReportError)
async def report_error_handler(_request: Request, exc: ReportError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code,
        content={"error": exc.code, "message": exc.message, "details": exc.details},
    )


@app.exception_handler(Exception)
async def unhandled_error_handler(_request: Request, exc: Exception) -> JSONResponse:
    msg = str(exc) if settings.dev_mode else "Internal server error."
    return JSONResponse(
        status_code=500,
        content={"error": "internal_error", "message": msg},
    )


app.include_router(reports.router)


@app.get("/health")
async def health() -> dict[str, object]:
    return {
        "status": "ok",
        "dev_mode": settings.dev_mode,
        "db_backend": repo.backend_name,
        "ai_provider": settings.ai_provider,
        "photo_ocr_backend": "azure-doc-intel",
        "azure_doc_intel_configured": settings.azure_doc_intel_configured,
    }


@app.get("/ready")
async def readiness() -> JSONResponse:
    if _service_ready:
        return JSONResponse(status_code=200, content={"status": "ready"})
    return JSONResponse(status_code=503, content={"status": "warming_up"})


@app.get("/ui", response_class=HTMLResponse)
async def dev_ui() -> HTMLResponse:
    if not settings.dev_mode:
        return HTMLResponse("<h3>UI disabled (DEV_MODE=false)</h3>", status_code=403)
    return HTMLResponse((STATIC_DIR / "ui.html").read_text(encoding="utf-8"))
