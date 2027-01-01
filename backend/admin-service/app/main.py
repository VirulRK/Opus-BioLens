"""FastAPI entrypoint for the BioLens System Admin Service."""

from __future__ import annotations

import logging

from fastapi import Depends, FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from pymongo.errors import PyMongoError

from app.config import Settings, get_settings
from app.errors import AdminServiceError
from app.routers import admin
from app.schemas import HealthResponse

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s [%(name)s] %(message)s",
)
logger = logging.getLogger(__name__)

_settings = get_settings()

app = FastAPI(
    title="BioLens System Admin API",
    version="1.1.0",
    description=(
        "RBAC-protected governance & compliance API for the BioLens System Admin Web Portal."
    ),
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=_settings.allowed_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type"],
)


@app.exception_handler(AdminServiceError)
async def handle_admin_service_error(_request: Request, exc: AdminServiceError) -> JSONResponse:
    """Translate domain errors into structured JSON error responses."""
    return JSONResponse(
        status_code=exc.status_code,
        content={"error": exc.code, "detail": exc.message, "details": exc.details},
    )


@app.exception_handler(PyMongoError)
async def handle_database_error(_request: Request, exc: PyMongoError) -> JSONResponse:
    """Catch database connectivity or write failures without leaking internal credentials."""
    logger.exception("MongoDB operation failed: %s", exc)
    return JSONResponse(
        status_code=503,
        content={
            "error": "database_unavailable",
            "detail": "Database operation failed. Please try again later.",
        },
    )


@app.exception_handler(Exception)
async def handle_unexpected_error(_request: Request, exc: Exception) -> JSONResponse:
    """Catch unexpected unhandled exceptions cleanly."""
    logger.exception("Unhandled admin-service error: %s", exc)
    return JSONResponse(
        status_code=500,
        content={"error": "internal_server_error", "detail": "An unexpected error occurred."},
    )


app.include_router(admin.router)


@app.get("/health", response_model=HealthResponse)
def health(settings: Settings = Depends(get_settings)) -> HealthResponse:
    """Return service liveness and MongoDB configuration status."""
    return HealthResponse(
        status="ok",
        service="biolens-admin-service",
        db_name=settings.mongo_db_name,
        mongo_configured=bool(settings.mongo_uri),
    )
