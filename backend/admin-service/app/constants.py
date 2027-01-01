"""Centralized enums and configuration constants for BioLens System Admin Service."""

from __future__ import annotations

from enum import Enum


class UserRole(str, Enum):
    """Supported platform RBAC roles."""

    PATIENT = "patient"
    LAB_ADMIN = "lab_admin"
    SYSTEM_ADMIN = "system_admin"


class UserStatus(str, Enum):
    """Account lifecycle status."""

    ACTIVE = "active"
    DISABLED = "disabled"


class LabStatus(str, Enum):
    """Partner laboratory governance status."""

    VERIFIED = "verified"
    PENDING = "pending"
    SUSPENDED = "suspended"


class BroadcastAudience(str, Enum):
    """Target audience groups for platform-wide notifications."""

    ALL_USERS = "all_users"
    PATIENTS = "patients"
    LAB_ADMINS = "lab_admins"


class BroadcastSeverity(str, Enum):
    """Notification severity levels displayed in client portals."""

    INFO = "info"
    SUCCESS = "success"
    WARNING = "warning"


class OcrStrictness(str, Enum):
    """OCR image quality enforcement tiers."""

    RELAXED = "relaxed"
    STANDARD = "standard"
    STRICT = "strict"


class AuditCategory(str, Enum):
    """Permanent write-only audit log categories."""

    ADMIN_ACTION = "ADMIN_ACTION"
    DOCTOR_ACCESS = "DOCTOR_ACCESS"
    FAMILY_ACCESS = "FAMILY_ACCESS"
    LAB_DELIVERY = "LAB_DELIVERY"
    SYSTEM_SECURITY = "SYSTEM_SECURITY"


# Database & pagination limits
MONGO_SERVER_SELECTION_TIMEOUT_MS = 5000
DEFAULT_LIST_LIMIT = 200
LAB_DELIVERIES_LIMIT = 100
DOCTOR_GRANTS_LIMIT = 100
DEFAULT_AUDIT_LIMIT = 150
MAX_AUDIT_LIMIT = 500
CSV_EXPORT_LIMIT = 1000

# Validation bounds
MIN_REASON_LENGTH = 4
MAX_REASON_LENGTH = 500
MIN_UPLOAD_MB = 2
MAX_UPLOAD_MB = 25
MIN_DOCTOR_SHARE_DAYS = 1
MAX_DOCTOR_SHARE_DAYS = 30
MIN_DEV_PASSWORD_LENGTH = 8

# Security & sanitization constants
INSECURE_DEFAULT_JWT_SECRET = "dev-admin-secret-change-me"
CSV_FORMULA_PREFIXES = ("=", "+", "-", "@", "\t", "\r")
DEFAULT_ADMIN_USER_AGENT = "BioLens-AdminWeb/1.0"
