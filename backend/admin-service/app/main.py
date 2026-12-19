"""FastAPI entrypoint for the BioLens System Admin Service."""
from __future__ import annotations

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import settings
from app.routers import admin

app = FastAPI(
    title="BioLens System Admin API",
    version="1.0.0",
    description="RBAC-protected governance & compliance API for the BioLens System Admin Web Portal.",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type"],
)

app.include_router(admin.router)


@app.get("/health")
def health() -> dict[str, object]:
    return {
        "status": "ok",
        "service": "biolens-admin-service",
        "db_name": settings.mongo_db_name,
        "mongo_configured": bool(settings.mongo_uri),
    }
