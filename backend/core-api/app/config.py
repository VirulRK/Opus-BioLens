"""Environment-driven settings for BioLens System Admin Service."""

from __future__ import annotations

import os
from dataclasses import dataclass, field
from functools import lru_cache
from pathlib import Path

from app.constants import INSECURE_DEFAULT_JWT_SECRET, MONGO_SERVER_SELECTION_TIMEOUT_MS

try:
    from dotenv import load_dotenv

    load_dotenv(Path(__file__).resolve().parents[1] / ".env")
except ImportError:
    pass


def _parse_bool(name: str, default: bool) -> bool:
    """Parse a boolean environment variable safely."""
    raw = os.getenv(name)
    if raw is None:
        return default
    return raw.strip().lower() in {"1", "true", "yes", "on"}


def _parse_int(name: str, default: int) -> int:
    """Parse an integer environment variable safely."""
    raw = os.getenv(name)
    if raw is None:
        return default
    try:
        return int(raw.strip())
    except ValueError:
        return default


@dataclass(frozen=True)
class Settings:
    """Immutable runtime configuration loaded from environment variables."""

    dev_mode: bool = field(default_factory=lambda: _parse_bool("DEV_MODE", False))
    mongo_uri: str = field(default_factory=lambda: os.getenv("MONGO_URI", "").strip())
    mongo_db_name: str = field(
        default_factory=lambda: os.getenv("MONGO_DB_NAME", "biolens_dev").strip()
    )
    mongo_timeout_ms: int = field(
        default_factory=lambda: _parse_int("MONGO_TIMEOUT_MS", MONGO_SERVER_SELECTION_TIMEOUT_MS)
    )
    jwt_secret: str = field(default_factory=lambda: os.getenv("JWT_SECRET", "").strip())
    jwt_algorithm: str = field(default_factory=lambda: os.getenv("JWT_ALGORITHM", "HS256").strip())
    jwt_expire_minutes: int = field(default_factory=lambda: _parse_int("JWT_EXPIRE_MINUTES", 60))
    max_failed_login_attempts: int = field(
        default_factory=lambda: _parse_int("MAX_FAILED_LOGIN_ATTEMPTS", 5)
    )
    ai_provider: str = field(
        default_factory=lambda: os.getenv("AI_PROVIDER", "mock").strip().lower()
    )
    ai_api_key: str = field(default_factory=lambda: os.getenv("AI_API_KEY", "").strip())
    ai_model: str = field(default_factory=lambda: os.getenv("AI_MODEL", "").strip())
    azure_openai_endpoint: str = field(
        default_factory=lambda: os.getenv("AZURE_OPENAI_ENDPOINT", "").strip()
    )
    azure_openai_api_version: str = field(
        default_factory=lambda: os.getenv("AZURE_OPENAI_API_VERSION", "2024-10-21").strip()
    )
    allowed_origins: list[str] = field(
        default_factory=lambda: [
            origin.strip()
            for origin in os.getenv(
                "ALLOWED_ORIGINS", "http://localhost:5174,http://localhost:3000"
            ).split(",")
            if origin.strip()
        ]
    )

    def resolved_jwt_secret(self) -> str:
        """Return a valid JWT signing secret, refusing insecure defaults outside DEV_MODE."""
        if self.jwt_secret and self.jwt_secret != INSECURE_DEFAULT_JWT_SECRET:
            return self.jwt_secret
        if self.dev_mode:
            return self.jwt_secret or INSECURE_DEFAULT_JWT_SECRET
        raise RuntimeError(
            "JWT_SECRET must be set to a strong non-default secret when DEV_MODE=false."
        )


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Return cached runtime settings (clearable in unit tests via cache_clear)."""
    return Settings()
