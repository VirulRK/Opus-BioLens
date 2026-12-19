"""Configuration loaded from environment variables or .env."""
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
    raw = os.getenv(name)
    if raw is None:
        return default
    return raw.strip().lower() in {"1", "true", "yes", "on"}


@dataclass(frozen=True)
class Settings:
    dev_mode: bool = field(default_factory=lambda: _bool("DEV_MODE", True))
    mongo_uri: str = field(default_factory=lambda: os.getenv("MONGO_URI", "").strip())
    mongo_db_name: str = field(default_factory=lambda: os.getenv("MONGO_DB_NAME", "biolens").strip())
    jwt_secret: str = field(default_factory=lambda: os.getenv("JWT_SECRET", "dev-admin-secret-change-me"))
    jwt_algorithm: str = field(default_factory=lambda: os.getenv("JWT_ALGORITHM", "HS256"))
    jwt_expire_minutes: int = field(default_factory=lambda: int(os.getenv("JWT_EXPIRE_MINUTES", "60")))
    allowed_origins: list[str] = field(
        default_factory=lambda: [
            o.strip()
            for o in os.getenv("ALLOWED_ORIGINS", "http://localhost:5174,http://localhost:3000").split(",")
            if o.strip()
        ]
    )


settings = Settings()
