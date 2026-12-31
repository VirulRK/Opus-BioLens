"""Original report file retrieval via Azure Blob Storage with local-disk fallback."""
from __future__ import annotations

from datetime import datetime, timedelta
from pathlib import Path
from typing import Any

from app.config import settings
from app.constants import (
    BLOB_RETENTION_DAYS,
    CONTENT_TYPE_BY_EXT,
    DEFAULT_CONTENT_TYPE_OCTET,
    DEFAULT_CONTENT_TYPE_PDF,
    BlobBackend,
    ErrorCode,
)
from app.db import parse_utc, utc_now
from app.errors import ServiceError

try:
    from azure.core.exceptions import ResourceNotFoundError
    from azure.storage.blob import BlobServiceClient

    AZURE_BLOB_AVAILABLE = True
except ImportError:
    ResourceNotFoundError = Exception  # type: ignore[misc,assignment]
    BlobServiceClient = None  # type: ignore[misc,assignment]
    AZURE_BLOB_AVAILABLE = False


class BlobService:
    """Streams original reports from private Azure Blob container or local fallback cache."""

    def __init__(
        self,
        connection_string: str | None = None,
        container_name: str | None = None,
        local_uploads_dir: Path | None = None,
    ) -> None:
        self._conn_str = (
            settings.azure_storage_connection_string if connection_string is None else connection_string.strip()
        )
        self._container_name = settings.azure_blob_container if container_name is None else container_name
        self._local_dir = settings.local_uploads_dir if local_uploads_dir is None else local_uploads_dir
        self._container_client: Any = None

        if self._conn_str and AZURE_BLOB_AVAILABLE:
            client = BlobServiceClient.from_connection_string(self._conn_str)
            self._container_client = client.get_container_client(self._container_name)
            self.backend = BlobBackend.AZURE_BLOB
        else:
            self.backend = BlobBackend.LOCAL_FALLBACK

    @property
    def backend_name(self) -> str:
        return self.backend.value

    def is_archived_after_retention(self, report: dict[str, Any], now: datetime | None = None) -> bool:
        created_at = report.get("created_at")
        if not created_at:
            return False
        current = now or utc_now()
        try:
            created_dt = parse_utc(created_at)
        except ValueError:
            return False
        return (current - created_dt) > timedelta(days=BLOB_RETENTION_DAYS)

    def _infer_ext(self, report: dict[str, Any]) -> str:
        ext = report.get("original_file_ext")
        if isinstance(ext, str) and ext.strip():
            return ext if ext.startswith(".") else f".{ext}"
        file_name = report.get("original_file_name")
        if isinstance(file_name, str) and "." in file_name:
            return Path(file_name).suffix.lower()
        return ".pdf"

    def _infer_content_type(self, file_name: str | None, ext: str) -> str:
        if file_name and "." in file_name:
            by_name = CONTENT_TYPE_BY_EXT.get(Path(file_name).suffix.lower())
            if by_name:
                return by_name
        return CONTENT_TYPE_BY_EXT.get(ext.lower(), DEFAULT_CONTENT_TYPE_OCTET)

    def _blob_path(self, profile_id: str, report_id: str, ext: str) -> str:
        return f"{profile_id}/{report_id}{ext}"

    def _find_local_file(self, profile_id: str, report_id: str, ext: str) -> Path | None:
        base = self._local_dir.resolve()
        if not base.exists():
            return None

        candidates: list[Path] = [
            base / profile_id / f"{report_id}{ext}",
            base / f"{report_id}{ext}",
        ]
        for subdir in (base / profile_id, base):
            if subdir.exists() and subdir.is_dir():
                try:
                    subdir.resolve().relative_to(base)
                except ValueError:
                    continue
                candidates.extend(sorted(subdir.glob(f"{report_id}.*")))

        for cand in candidates:
            if not cand.exists() or not cand.is_file():
                continue
            try:
                cand.resolve().relative_to(base)
            except ValueError:
                continue
            return cand
        return None

    def describe_original_file(self, report: dict[str, Any], now: datetime | None = None) -> dict[str, Any]:
        """Return portal-safe metadata describing original report file availability."""
        profile_id = str(report.get("profile_id", ""))
        report_id = str(report.get("_id", report.get("id", "")))
        ext = self._infer_ext(report)
        file_name = report.get("original_file_name") or f"{report_id}{ext}"
        content_type = report.get("original_file_content_type") or self._infer_content_type(file_name, ext)
        size_bytes = report.get("original_file_size_bytes")

        if self.is_archived_after_retention(report, now=now):
            return {
                "available": False,
                "archived_after_retention": True,
                "file_name": file_name,
                "size_bytes": int(size_bytes) if isinstance(size_bytes, (int, float)) else None,
                "content_type": content_type,
            }

        if self._container_client is not None:
            blob_path = report.get("blob_path") or self._blob_path(profile_id, report_id, ext)
            blob_client = self._container_client.get_blob_client(blob_path)
            try:
                props = blob_client.get_blob_properties()
                return {
                    "available": True,
                    "archived_after_retention": False,
                    "file_name": file_name,
                    "size_bytes": int(getattr(props, "size", size_bytes or 0)),
                    "content_type": content_type or DEFAULT_CONTENT_TYPE_PDF,
                }
            except ResourceNotFoundError:
                return {
                    "available": False,
                    "archived_after_retention": False,
                    "file_name": file_name,
                    "size_bytes": None,
                    "content_type": content_type,
                }

        local_path = self._find_local_file(profile_id, report_id, ext)
        if local_path is None:
            return {
                "available": False,
                "archived_after_retention": False,
                "file_name": file_name,
                "size_bytes": int(size_bytes) if isinstance(size_bytes, (int, float)) else None,
                "content_type": content_type,
            }

        return {
            "available": True,
            "archived_after_retention": False,
            "file_name": file_name or local_path.name,
            "size_bytes": int(local_path.stat().st_size),
            "content_type": self._infer_content_type(local_path.name, local_path.suffix),
        }

    def read_original_file(self, report: dict[str, Any], now: datetime | None = None) -> tuple[bytes, str, str]:
        """Return (bytes, file_name, content_type) or raise 410 original_file_archived."""
        if self.is_archived_after_retention(report, now=now):
            raise ServiceError(
                ErrorCode.ORIGINAL_FILE_ARCHIVED,
                "Original file has been archived after the 90-day retention period.",
                410,
                details={"retention_days": BLOB_RETENTION_DAYS},
            )

        profile_id = str(report.get("profile_id", ""))
        report_id = str(report.get("_id", report.get("id", "")))
        ext = self._infer_ext(report)
        file_name = report.get("original_file_name") or f"{report_id}{ext}"

        if self._container_client is not None:
            blob_path = report.get("blob_path") or self._blob_path(profile_id, report_id, ext)
            blob_client = self._container_client.get_blob_client(blob_path)
            try:
                data = blob_client.download_blob().readall()
                content_type = report.get("original_file_content_type") or self._infer_content_type(file_name, ext)
                return data, file_name, content_type
            except ResourceNotFoundError as exc:
                raise ServiceError(
                    ErrorCode.ORIGINAL_FILE_ARCHIVED,
                    "Original report file is no longer available.",
                    410,
                ) from exc

        local_path = self._find_local_file(profile_id, report_id, ext)
        if local_path is None:
            raise ServiceError(
                ErrorCode.ORIGINAL_FILE_ARCHIVED,
                "Original report file is no longer available.",
                410,
            )

        content_type = self._infer_content_type(local_path.name, local_path.suffix)
        return local_path.read_bytes(), file_name, content_type


blob_service = BlobService()
