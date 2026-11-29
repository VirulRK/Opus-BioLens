from __future__ import annotations

import os
from dataclasses import dataclass, field
from functools import lru_cache
from pathlib import Path

try:
    from dotenv import load_dotenv

    load_dotenv()
except ImportError:
    pass


def _as_bool(value: str | None, default: bool = False) -> bool:
    if value is None:
        return default
    return value.strip().lower() in {"1", "true", "yes", "on"}


@dataclass(frozen=True)
class Settings:
    app_name: str = field(default_factory=lambda: os.getenv("APP_NAME", "BioLens Report Ingestion Service"))
    app_env: str = field(default_factory=lambda: os.getenv("APP_ENV", "development"))
    app_version: str = field(default_factory=lambda: os.getenv("APP_VERSION", "1.2.0"))
    cors_origins_raw: str = field(default_factory=lambda: os.getenv("CORS_ORIGINS", "*"))

    save_uploaded_files: bool = field(default_factory=lambda: _as_bool(os.getenv("SAVE_UPLOADED_FILES"), True))
    upload_dir: Path = field(default_factory=lambda: Path(os.getenv("UPLOAD_DIR", "local_uploads")))
    max_upload_mb: int = field(default_factory=lambda: int(os.getenv("MAX_UPLOAD_MB", "25")))

    # OCR Settings
    pdf_min_native_chars_per_page: int = field(
        default_factory=lambda: int(os.getenv("PDF_MIN_NATIVE_CHARS_PER_PAGE", "40"))
    )
    pdf_render_dpi: int = field(default_factory=lambda: int(os.getenv("PDF_RENDER_DPI", "300")))
    pdf_ocr_embedded_images: bool = field(
        default_factory=lambda: _as_bool(os.getenv("PDF_OCR_EMBEDDED_IMAGES"), True)
    )
    image_min_width_px: int = field(default_factory=lambda: int(os.getenv("IMAGE_MIN_WIDTH_PX", "1200")))
    enable_paddle_ocr: bool = field(default_factory=lambda: _as_bool(os.getenv("ENABLE_PADDLE_OCR"), True))
    paddle_ocr_lang: str = field(default_factory=lambda: os.getenv("PADDLE_OCR_LANG", "en"))

    # Strict 2-Outcome OCR Quality Gate (Accepted -> Presidio, or Retake Required)
    ocr_min_alnum_chars: int = field(default_factory=lambda: int(os.getenv("OCR_MIN_ALNUM_CHARS", "25")))
    ocr_min_words: int = field(default_factory=lambda: int(os.getenv("OCR_MIN_WORDS", "4")))
    ocr_accept_confidence: float = field(
        default_factory=lambda: float(os.getenv("OCR_ACCEPT_CONFIDENCE", "0.80"))
    )
    ocr_line_low_confidence: float = field(
        default_factory=lambda: float(os.getenv("OCR_LINE_LOW_CONFIDENCE", "0.72"))
    )
    ocr_max_low_conf_line_ratio: float = field(
        default_factory=lambda: float(os.getenv("OCR_MAX_LOW_CONF_LINE_RATIO", "0.18"))
    )
    image_min_sharpness: float = field(default_factory=lambda: float(os.getenv("IMAGE_MIN_SHARPNESS", "45.0")))
    image_min_tile_sharpness: float = field(
        default_factory=lambda: float(os.getenv("IMAGE_MIN_TILE_SHARPNESS", "28.0"))
    )

    # Presidio Handoff
    presidio_service_url: str = field(default_factory=lambda: os.getenv("PRESIDIO_SERVICE_URL", "").strip())
    presidio_timeout_seconds: float = field(
        default_factory=lambda: float(os.getenv("PRESIDIO_TIMEOUT_SECONDS", "15"))
    )

    @property
    def cors_origins(self) -> list[str]:
        if self.cors_origins_raw.strip() == "*":
            return ["*"]
        return [o.strip() for o in self.cors_origins_raw.split(",") if o.strip()]


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    return Settings()
