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


def _bool(name: str, default: bool) -> bool:
    val = os.getenv(name)
    if val is None:
        return default
    return val.strip().lower() in {"1", "true", "yes", "on"}


@dataclass(frozen=True)
class Settings:
    dev_mode: bool = field(default_factory=lambda: _bool("DEV_MODE", True))
    allowed_origins: list[str] = field(
        default_factory=lambda: [
            o.strip()
            for o in os.getenv("ALLOWED_ORIGINS", "http://localhost:3000,http://localhost:8000").split(",")
            if o.strip()
        ]
    )

    # Upload & OCR limits
    max_file_bytes: int = 10 * 1024 * 1024  # 10 MB
    max_pdf_pages: int = 20
    ocr_max_concurrency: int = field(default_factory=lambda: int(os.getenv("OCR_MAX_CONCURRENCY", "2")))
    low_conf_threshold: float = 0.80
    poor_photo_conf_threshold: float = 0.90

    # Azure AI Document Intelligence (required for uploaded photos, scanned PDFs, and raster letterheads)
    # Digital PDFs always use PyMuPDF native locally at zero cost.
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

    # MongoDB
    mongo_uri: str = field(default_factory=lambda: os.getenv("MONGO_URI", ""))
    mongo_db_name: str = field(default_factory=lambda: os.getenv("MONGO_DB_NAME", "biolens"))

    # Auth
    jwt_secret: str = field(default_factory=lambda: os.getenv("JWT_SECRET", "dev-secret-change-me"))
    jwt_algorithm: str = field(default_factory=lambda: os.getenv("JWT_ALGORITHM", "HS256"))

    # Frontier AI provider
    ai_provider: str = field(default_factory=lambda: os.getenv("AI_PROVIDER", "mock").lower())
    ai_api_key: str = field(default_factory=lambda: os.getenv("AI_API_KEY", ""))
    ai_model: str = field(default_factory=lambda: os.getenv("AI_MODEL", ""))
    azure_openai_endpoint: str = field(default_factory=lambda: os.getenv("AZURE_OPENAI_ENDPOINT", ""))
    azure_openai_api_version: str = field(
        default_factory=lambda: os.getenv("AZURE_OPENAI_API_VERSION", "2024-10-21")
    )

    @property
    def azure_doc_intel_configured(self) -> bool:
        return bool(self.azure_doc_intel_endpoint and self.azure_doc_intel_key)


settings = Settings()
