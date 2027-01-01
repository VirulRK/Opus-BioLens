"""Application settings loaded from environment variables or .env file."""
from __future__ import annotations

import os
from dataclasses import dataclass, field
from pathlib import Path

try:
    from dotenv import load_dotenv

    load_dotenv(Path(__file__).resolve().parents[1] / ".env")
except ImportError:
    pass


def _parse_bool(name: str, default: bool) -> bool:
    raw = os.getenv(name)
    if raw is None:
        return default
    return raw.strip().lower() in {"1", "true", "yes", "on"}


def _parse_origins(raw: str) -> list[str]:
    return [origin.strip() for origin in raw.split(",") if origin.strip()]


DEFAULT_ALLOWED_ORIGINS = "http://localhost:5173,http://127.0.0.1:5173,http://localhost:3000,http://127.0.0.1:3000"
DEFAULT_LOCAL_UPLOADS_DIR = Path(__file__).resolve().parents[1] / ".local_cache" / "uploads"


@dataclass(frozen=True)
class Settings:
    dev_mode: bool = field(default_factory=lambda: _parse_bool("DEV_MODE", True))
    mongo_uri: str = field(default_factory=lambda: os.getenv("MONGO_URI", "").strip())
    mongo_db_name: str = field(default_factory=lambda: os.getenv("MONGO_DB_NAME", "biolens").strip())
    jwt_secret: str = field(default_factory=lambda: os.getenv("JWT_SECRET", "dev-jwt-secret-change-me"))
    jwt_algorithm: str = field(default_factory=lambda: os.getenv("JWT_ALGORITHM", "HS256"))
    portal_session_secret: str = field(
        default_factory=lambda: os.getenv("PORTAL_SESSION_SECRET", "dev-portal-session-secret-change-me")
    )
    azure_storage_connection_string: str = field(
        default_factory=lambda: os.getenv("AZURE_STORAGE_CONNECTION_STRING", "").strip()
    )
    azure_blob_container: str = field(
        default_factory=lambda: os.getenv("AZURE_BLOB_CONTAINER", "original-reports").strip()
    )
    portal_base_url: str = field(
        default_factory=lambda: os.getenv("PORTAL_BASE_URL", "http://localhost:5173").strip().rstrip("/")
    )
    allowed_origins: list[str] = field(
        default_factory=lambda: _parse_origins(os.getenv("ALLOWED_ORIGINS", DEFAULT_ALLOWED_ORIGINS))
    )
    dev_user_id: str = field(default_factory=lambda: os.getenv("DEV_USER_ID", "user_sample_001").strip())
    dev_profile_id: str = field(default_factory=lambda: os.getenv("DEV_PROFILE_ID", "prof_sample_001").strip())
    local_uploads_dir: Path = field(
        default_factory=lambda: Path(os.getenv("LOCAL_UPLOADS_DIR", str(DEFAULT_LOCAL_UPLOADS_DIR)))
    )


settings = Settings()
