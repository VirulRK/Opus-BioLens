"""Private Azure Blob Storage service for original lab PDFs/photos with local dev fallback."""
from __future__ import annotations

import logging
import mimetypes
from pathlib import Path
from typing import Any

from app.config import settings

logger = logging.getLogger(__name__)

try:
    from azure.core.exceptions import ResourceExistsError, ResourceNotFoundError
    from azure.storage.blob import BlobServiceClient, ContentSettings

    AZURE_BLOB_AVAILABLE = True
except ImportError:
    AZURE_BLOB_AVAILABLE = False
    ResourceExistsError = Exception  # type: ignore[assignment,misc]
    ResourceNotFoundError = Exception  # type: ignore[assignment,misc]

DEFAULT_LOCAL_UPLOADS_DIR = Path(__file__).resolve().parents[2] / ".local_cache" / "uploads"


class BlobStorageService:
    """Stores original uploaded report files in private Azure Blob Storage.

    In Azure environments (dev/staging/prod), reads `AZURE_STORAGE_CONNECTION_STRING`
    and `AZURE_BLOB_CONTAINER`. In local development without Azure Blob credentials,
    falls back cleanly to `.local_cache/uploads` so local runs remain frictionless.
    """

    def __init__(
        self,
        *,
        force_local: bool = False,
        local_dir: Path | None = None,
    ) -> None:
        self._force_local = force_local
        self._local_dir = local_dir or DEFAULT_LOCAL_UPLOADS_DIR
        self._container_client: Any = None
        self._initialized = False

    def _ensure_container(self) -> Any:
        if self._initialized:
            return self._container_client
        self._initialized = True
        if self._force_local or not settings.azure_blob_configured or not AZURE_BLOB_AVAILABLE:
            if not self._force_local and settings.azure_blob_configured and not AZURE_BLOB_AVAILABLE:
                logger.warning("azure-storage-blob is not installed; falling back to local cache.")
            return None
        try:
            service = BlobServiceClient.from_connection_string(settings.azure_storage_connection_string)
            container = service.get_container_client(settings.azure_blob_container)
            try:
                container.create_container()
            except ResourceExistsError:
                pass
            self._container_client = container
            logger.info("Connected to Azure Blob container '%s'.", settings.azure_blob_container)
        except Exception as exc:
            logger.error("Failed to initialize Azure Blob container: %s", exc)
            self._container_client = None
        return self._container_client

    @property
    def backend_name(self) -> str:
        return "azure_blob" if self._ensure_container() is not None else "local_cache"

    @staticmethod
    def build_blob_name(user_id: str, report_id: str, filename: str | None, file_type: str) -> str:
        ext = Path(filename or "").suffix.lower() or f".{file_type}"
        safe_user = "".join(ch for ch in user_id if ch.isalnum() or ch in {"-", "_"}) or "user"
        return f"{safe_user}/{report_id}{ext}"

    def upload_file(
        self,
        user_id: str,
        report_id: str,
        filename: str | None,
        file_type: str,
        data: bytes,
    ) -> dict[str, Any]:
        """Persist original report bytes to Azure Blob (or local dev cache) and return metadata."""
        blob_name = self.build_blob_name(user_id, report_id, filename, file_type)
        content_type = mimetypes.guess_type(filename or blob_name)[0] or "application/octet-stream"
        container = self._ensure_container()

        if container is not None:
            try:
                blob_client = container.get_blob_client(blob_name)
                blob_client.upload_blob(
                    data,
                    overwrite=True,
                    content_settings=ContentSettings(content_type=content_type),
                )
                return {
                    "storage_backend": "azure_blob",
                    "blob_container": settings.azure_blob_container,
                    "blob_name": blob_name,
                    "content_type": content_type,
                    "size_bytes": len(data),
                }
            except Exception as exc:
                logger.error("Azure Blob upload failed for report %s: %s", report_id, exc)
                if not settings.dev_mode:
                    raise

        # Local dev fallback
        try:
            self._local_dir.mkdir(parents=True, exist_ok=True)
            ext = Path(blob_name).suffix or ".bin"
            local_path = self._local_dir / f"{report_id}{ext}"
            local_path.write_bytes(data)
            return {
                "storage_backend": "local_cache",
                "blob_container": None,
                "blob_name": local_path.name,
                "content_type": content_type,
                "size_bytes": len(data),
            }
        except OSError as exc:
            logger.warning("Local upload cache write failed for report %s: %s", report_id, exc)
            return {
                "storage_backend": "none",
                "blob_container": None,
                "blob_name": None,
                "content_type": content_type,
                "size_bytes": len(data),
            }

    def download_file(self, report_id: str, blob_name: str | None = None) -> bytes | None:
        """Download original uploaded bytes from Azure Blob or local dev cache."""
        container = self._ensure_container()
        if container is not None and blob_name:
            try:
                blob_client = container.get_blob_client(blob_name)
                return bytes(blob_client.download_blob().readall())
            except ResourceNotFoundError:
                logger.info("Blob '%s' not found in Azure container.", blob_name)
            except Exception as exc:
                logger.warning("Azure Blob download failed for '%s': %s", blob_name, exc)

        if self._local_dir.exists():
            if blob_name:
                direct = self._local_dir / Path(blob_name).name
                if direct.exists():
                    return direct.read_bytes()
            for cand in self._local_dir.glob(f"{report_id}.*"):
                return cand.read_bytes()
        return None

    def delete_file(self, report_id: str, blob_name: str | None = None) -> None:
        """Delete stored original report bytes from Azure Blob or local dev cache."""
        container = self._ensure_container()
        if container is not None and blob_name:
            try:
                container.get_blob_client(blob_name).delete_blob(delete_snapshots="include")
            except ResourceNotFoundError:
                pass
            except Exception as exc:
                logger.warning("Azure Blob delete failed for '%s': %s", blob_name, exc)

        if self._local_dir.exists():
            for cand in self._local_dir.glob(f"{report_id}.*"):
                try:
                    cand.unlink(missing_ok=True)
                except OSError as exc:
                    logger.warning("Failed to unlink local cache file '%s': %s", cand, exc)


blob_storage = BlobStorageService()


def get_blob_storage() -> BlobStorageService:
    """FastAPI dependency provider for BlobStorageService (easily overridden in tests)."""
    return blob_storage
