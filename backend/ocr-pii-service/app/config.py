"""Application settings loaded from environment variables (and optional .env file)."""
from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path

try:
    from dotenv import load_dotenv

    load_dotenv(Path(__file__).resolve().parents[1] / ".env")
except ImportError:
    pass

INSECURE_DEFAULT_JWT_SECRET = "dev-secret-change-me"


def _bool(name: str, default: bool) -> bool:
    val = os.getenv(name)
    if val is None:
        return default
    return val.strip().lower() in {"1", "true", "yes", "on"}


def _int(name: str, default: int, minimum: int = 1) -> int:
    raw = os.getenv(name)
    if raw is None:
        return default
    try:
        return max(minimum, int(raw.strip()))
    except ValueError:
        return default


def _float(name: str, default: float) -> float:
    raw = os.getenv(name)
    if raw is None:
        return default
    try:
        return float(raw.strip())
    except ValueError:
        return default


@dataclass(frozen=True)
class Settings:
    """Typed runtime configuration loaded strictly from environment variables."""

    # Safe production default: DEV_MODE is OFF unless explicitly enabled in .env / CI.
    dev_mode: bool = field(default_factory=lambda: _bool("DEV_MODE", False))
    allowed_origins: list[str] = field(
        default_factory=lambda: [
            o.strip()
            for o in os.getenv("ALLOWED_ORIGINS", "http://localhost:3000,http://localhost:8000").split(",")
            if o.strip()
        ]
    )

    # Upload & OCR limits (configurable via env, zero hardcoded magic literals in business logic)
    max_file_mb: int = field(default_factory=lambda: _int("MAX_FILE_MB", 10, minimum=1))
    max_pdf_pages: int = field(default_factory=lambda: _int("MAX_PDF_PAGES", 20, minimum=1))
    ocr_max_concurrency: int = field(default_factory=lambda: _int("OCR_MAX_CONCURRENCY", 2, minimum=1))
    low_conf_threshold: float = field(default_factory=lambda: _float("LOW_CONF_THRESHOLD", 0.80))
    poor_photo_conf_threshold: float = field(default_factory=lambda: _float("POOR_PHOTO_CONF_THRESHOLD", 0.90))

    # Azure AI Document Intelligence (required for uploaded photos, scanned PDFs, and raster letterheads)
    azure_doc_intel_endpoint: str = field(
        default_factory=lambda: os.getenv("AZURE_DOC_INTEL_ENDPOINT", "").strip()
    )
    azure_doc_intel_key: str = field(
        default_factory=lambda: os.getenv("AZURE_DOC_INTEL_KEY", "").strip()
    )
    azure_doc_intel_model: str = field(
        default_factory=lambda: os.getenv("AZURE_DOC_INTEL_MODEL", "prebuilt-layout").strip()
    )
    azure_doc_intel_api_version: str = field(
        default_factory=lambda: os.getenv("AZURE_DOC_INTEL_API_VERSION", "2024-11-30").strip()
    )

    # Azure Blob Storage (original-reports-dev / original-reports-staging / original-reports)
    azure_storage_connection_string: str = field(
        default_factory=lambda: os.getenv("AZURE_STORAGE_CONNECTION_STRING", "").strip()
    )
    azure_blob_container: str = field(
        default_factory=lambda: os.getenv("AZURE_BLOB_CONTAINER", "original-reports").strip()
    )

    # MongoDB
    mongo_uri: str = field(default_factory=lambda: os.getenv("MONGO_URI", "").strip())
    mongo_db_name: str = field(default_factory=lambda: os.getenv("MONGO_DB_NAME", "biolens").strip())

    # Authentication (JWT)
    jwt_secret: str = field(default_factory=lambda: os.getenv("JWT_SECRET", "").strip())
    jwt_algorithm: str = field(default_factory=lambda: os.getenv("JWT_ALGORITHM", "HS256").strip())

    # Frontier AI provider
    ai_provider: str = field(default_factory=lambda: os.getenv("AI_PROVIDER", "mock").strip().lower())
    ai_api_key: str = field(default_factory=lambda: os.getenv("AI_API_KEY", "").strip())
    ai_model: str = field(default_factory=lambda: os.getenv("AI_MODEL", "").strip())
    azure_openai_endpoint: str = field(default_factory=lambda: os.getenv("AZURE_OPENAI_ENDPOINT", "").strip())
    azure_openai_api_version: str = field(
        default_factory=lambda: os.getenv("AZURE_OPENAI_API_VERSION", "2024-10-21").strip()
    )

    @property
    def max_file_bytes(self) -> int:
        return self.max_file_mb * 1024 * 1024

    @property
    def azure_doc_intel_configured(self) -> bool:
        return bool(self.azure_doc_intel_endpoint and self.azure_doc_intel_key)

    @property
    def azure_blob_configured(self) -> bool:
        return bool(self.azure_storage_connection_string and self.azure_blob_container)


settings = Settings()
