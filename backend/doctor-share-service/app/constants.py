"""Centralized constants, enums, and collection names for Doctor Share Service."""
from __future__ import annotations

from enum import Enum
import string

SERVICE_NAME = "doctor-share-service"
API_VERSION = "1.0.0"

# Security & expiry policy
OTP_GRACE_MINUTES = 10
MAX_DURATION_DAYS = 30
MIN_DURATION_HOURS = 1
MAX_DURATION_HOURS = MAX_DURATION_DAYS * 24
MAX_VERIFY_ATTEMPTS = 5
VERIFY_WINDOW_MINUTES = 10
BLOB_RETENTION_DAYS = 90

# Token & access code generation
ACCESS_CODE_LENGTH = 8
ACCESS_CODE_GROUP_SIZE = 4
ACCESS_CODE_CHARSET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
SHARE_TOKEN_CHARSET = string.ascii_letters + string.digits
SHARE_TOKEN_LENGTH = 32
SHARE_PATH_PREFIX = "/dr/"
SHORT_PATH_PREFIX = "/dr/"

# Field constraints
EXTENSION_NOTE_MAX_LENGTH = 240
SESSION_NAME_MAX_LENGTH = 100
NOTIFICATION_LIST_LIMIT = 100

# Auth & HTTP constants
DOCTOR_PORTAL_SCOPE = "doctor_portal"
HEADER_PROFILE_ID = "X-BioLens-Profile-Id"
AUTH_BEARER_PREFIX = "bearer "
CACHE_CONTROL_NO_STORE = "no-store, max-age=0"

# MongoDB collection names
COL_GRANTS = "temporary_access_grants"
COL_AUDIT_LOGS = "audit_logs"
COL_NOTIFICATIONS = "notifications"
COL_REPORTS = "reports"
COL_PROFILES = "profiles"
COL_PROFILE_ACCESS = "profile_access"
COL_USERS = "users"

# MongoDB index names (strictly NO TTL index on temporary_access_grants)
IDX_GRANTS_TOKEN_HASH = "idx_grants_token_hash"
IDX_GRANTS_PROFILE_ACTIVE = "idx_grants_profile_active"
IDX_AUDIT_PROFILE_TIME = "idx_audit_profile_time"
IDX_AUDIT_GRANT = "idx_audit_grant"
IDX_NOTIFICATIONS_USER_READ = "idx_notifications_user_read"

# Event & notification identifiers
EVENT_CATEGORY_DOCTOR_ACCESS = "DOCTOR_ACCESS"
NOTIFICATION_TYPE_DOCTOR_QR = "doctorQr"

# Projections (Rule 3: never expose AI analysis, raw OCR snapshot, or legacy redaction counts)
REPORT_PORTAL_PROJECTION: dict[str, int] = {"analysis": 0, "snapshot": 0, "redaction_counts": 0}
USER_NAME_ONLY_PROJECTION: dict[str, int] = {"full_name": 1}

# Defaults
DEFAULT_PATIENT_NAME = "Patient"
DEFAULT_USER_AGENT = "unknown"
DEFAULT_CLIENT_IP = "0.0.0.0"
DEFAULT_CONTENT_TYPE_PDF = "application/pdf"
DEFAULT_CONTENT_TYPE_OCTET = "application/octet-stream"
CONTENT_TYPE_BY_EXT: dict[str, str] = {
    ".pdf": "application/pdf",
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".webp": "image/webp",
    ".heic": "image/heic",
}

HOURS_PER_UNIT: dict[str, int] = {
    "Hours": 1,
    "Days": 24,
    "Weeks": 168,
}


class DurationMode(str, Enum):
    PRESET = "preset"
    CUSTOM = "custom"


class DurationUnit(str, Enum):
    HOURS = "Hours"
    DAYS = "Days"
    WEEKS = "Weeks"


class GrantStatus(str, Enum):
    ACTIVE = "active"
    EXPIRED = "expired"
    REVOKED = "revoked"
    REMOVED_BY_DOCTOR = "removed_by_doctor"


class PortalSessionStatus(str, Enum):
    ACTIVE = "active"
    LOCKED_OTP_REQUIRED = "locked_otp_required"
    EXPIRED = "expired"
    REVOKED = "revoked"
    REMOVED_BY_DOCTOR = "removed_by_doctor"


class RevokedBy(str, Enum):
    PATIENT = "patient"
    DOCTOR = "doctor"


class ExtensionStatus(str, Enum):
    PENDING = "pending"
    APPROVED = "approved"
    IGNORED = "ignored"
    DECLINED = "declined"


class ExtensionAction(str, Enum):
    APPROVE = "approve"
    IGNORE = "ignore"
    DECLINE = "decline"


class FileDisposition(str, Enum):
    INLINE = "inline"
    ATTACHMENT = "attachment"


class AccessRole(str, Enum):
    PRIVILEGED = "privileged"
    VIEW_ONLY = "view_only"


class ActorRole(str, Enum):
    PATIENT = "patient"
    DOCTOR = "doctor"
    SYSTEM = "system"


class NotificationActionType(str, Enum):
    EXTENSION_REQUESTED = "extension_requested"
    EXTENSION_APPROVED = "extension_approved"
    EXTENSION_IGNORED = "extension_ignored"
    EXTENSION_DECLINED = "extension_declined"
    PASS_REMOVED_BY_DOCTOR = "pass_removed_by_doctor"


class AuditAction(str, Enum):
    PASS_CREATED = "PASS_CREATED"
    PASS_UPDATED = "PASS_UPDATED"
    PASS_REVOKED = "PASS_REVOKED"
    PASS_REACTIVATED = "PASS_REACTIVATED"
    EXTENSION_REQUESTED = "EXTENSION_REQUESTED"
    EXTENSION_APPROVED = "EXTENSION_APPROVED"
    EXTENSION_IGNORED = "EXTENSION_IGNORED"
    EXTENSION_DECLINED = "EXTENSION_DECLINED"
    PORTAL_ACCESS_GRANTED = "PORTAL_ACCESS_GRANTED"
    PORTAL_ACCESS_CODE_REQUIRED = "PORTAL_ACCESS_CODE_REQUIRED"
    PORTAL_ACCESS_CODE_FAILED = "PORTAL_ACCESS_CODE_FAILED"
    PORTAL_RATE_LIMITED = "PORTAL_RATE_LIMITED"
    SESSION_UNLOCKED = "SESSION_UNLOCKED"
    SESSION_REMOVED_BY_DOCTOR = "SESSION_REMOVED_BY_DOCTOR"
    PDF_VIEWED = "PDF_VIEWED"
    PDF_DOWNLOADED = "PDF_DOWNLOADED"


class ErrorCode(str, Enum):
    UNAUTHORIZED = "unauthorized"
    INVALID_TOKEN = "invalid_token"
    FORBIDDEN = "forbidden"
    PROFILE_NOT_FOUND = "profile_not_found"
    INVALID_DURATION = "invalid_duration"
    INVALID_REPORTS = "invalid_reports"
    GRANT_NOT_FOUND = "grant_not_found"
    GRANT_REVOKED = "grant_revoked"
    GRANT_EXPIRED = "grant_expired"
    ACCESS_CODE_REQUIRED = "access_code_required"
    INVALID_ACCESS_CODE = "invalid_access_code"
    RATE_LIMITED = "rate_limited"
    SESSION_LOCKED = "session_locked"
    INVALID_SESSION = "invalid_session"
    REPORT_NOT_FOUND = "report_not_found"
    ORIGINAL_FILE_ARCHIVED = "original_file_archived"
    EXTENSION_NOT_FOUND = "extension_not_found"
    NOTIFICATION_NOT_FOUND = "notification_not_found"
    VALIDATION_ERROR = "validation_error"
    INTERNAL_ERROR = "internal_error"


class DbBackend(str, Enum):
    MONGODB = "mongodb"
    MEMORY = "memory"


class BlobBackend(str, Enum):
    AZURE_BLOB = "azure_blob"
    LOCAL_FALLBACK = "local_fallback"
