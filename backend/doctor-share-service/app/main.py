"""FastAPI entrypoint for the BioLens Doctor Share Service."""
from __future__ import annotations

from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.config import settings
from app.constants import API_VERSION, HEADER_PROFILE_ID, SERVICE_NAME
from app.db import db
from app.errors import register_exception_handlers
from app.routers import doctor_share, portal
from app.services.blob_service import blob_service


@asynccontextmanager
async def lifespan(_app: FastAPI):
    db.ensure_indexes()
    if settings.dev_mode:
        db.seed_dev_data()
    yield
    db.close()


app = FastAPI(
    title="BioLens Doctor Share API",
    version=API_VERSION,
    description="Zero-trust temporary medical report sharing backend for BioLens.",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type", HEADER_PROFILE_ID],
)

register_exception_handlers(app)
app.include_router(doctor_share.router)
app.include_router(portal.router)


@app.get("/health")
def health() -> dict[str, object]:
    """Liveness endpoint reporting active storage backends."""
    return {
        "status": "ok",
        "service": SERVICE_NAME,
        "db_backend": db.backend_name,
        "blob_backend": blob_service.backend_name,
        "dev_mode": settings.dev_mode,
    }


@app.get("/ready")
def ready() -> JSONResponse:
    """Readiness probe verifying database connectivity."""
    try:
        db.ping()
        return JSONResponse(status_code=200, content={"status": "ready"})
    except Exception:
        return JSONResponse(status_code=503, content={"status": "unavailable"})
