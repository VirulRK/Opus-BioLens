"""
Main FastAPI application entry point for Opus-BioLens backend.
"""

from contextlib import asynccontextmanager
from datetime import datetime, timezone
from fastapi import FastAPI, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from database import ping_database, close_database, DATABASE_NAME, MONGODB_URI


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Lifecycle manager for startup and shutdown events."""
    # Startup: check initial database connectivity if configured
    if MONGODB_URI:
        connected, reason = ping_database()
        if connected:
            print("[INFO] Connected to MongoDB Atlas successfully.")
        else:
            print(f"[WARN] MongoDB Atlas ping failed at startup ({reason}). Will retry on demand.")
    else:
        print("[INFO] Running without MONGODB_URI configured. Set MONGODB_URI in .env to connect to MongoDB Atlas.")

    yield

    # Shutdown: cleanly close database client
    close_database()
    print("[INFO] Application shutdown complete.")


app = FastAPI(
    title="Opus-BioLens API",
    description="FastAPI Backend for the Opus-BioLens Flutter application",
    version="1.0.0",
    lifespan=lifespan,
)

# Enable CORS for frontend cross-origin requests
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get(
    "/",
    summary="Root API Endpoint",
    tags=["Root"],
)
async def root():
    """Returns welcome message, API version, and documentation link."""
    return {
        "message": "Welcome to Opus-BioLens Backend API",
        "status": "online",
        "version": "1.0.0",
        "docs_url": "/docs",
        "health_url": "/health",
    }


@app.get(
    "/health",
    summary="Health Check Endpoint",
    tags=["System"],
)
async def health_check():
    """
    Health check endpoint reporting API and database connectivity status.
    Credentials and connection strings are never exposed in responses.
    """
    db_connected, db_message = ping_database()

    db_status = "connected" if db_connected else ("not_configured" if not MONGODB_URI else "disconnected")

    overall_status = "healthy" if db_connected else ("ready" if not MONGODB_URI else "degraded")

    response_data = {
        "status": overall_status,
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "services": {
            "api": "up",
            "database": {
                "name": DATABASE_NAME,
                "status": db_status,
                "message": db_message,
            },
        },
    }

    # Return 200 OK so health probes recognize the API service is up
    return JSONResponse(
        status_code=status.HTTP_200_OK,
        content=response_data,
    )
