"""Token, access code, hashing, grace window, rate limiter, and portal session JWT helpers."""
from __future__ import annotations

import hashlib
import hmac
import math
import secrets
import threading
from datetime import datetime, timedelta

import jwt

from app.config import settings
from app.constants import (
    ACCESS_CODE_CHARSET,
    ACCESS_CODE_GROUP_SIZE,
    ACCESS_CODE_LENGTH,
    DOCTOR_PORTAL_SCOPE,
    MAX_DURATION_HOURS,
    MAX_VERIFY_ATTEMPTS,
    MIN_DURATION_HOURS,
    OTP_GRACE_MINUTES,
    SHARE_TOKEN_CHARSET,
    SHARE_TOKEN_LENGTH,
    VERIFY_WINDOW_MINUTES,
    ErrorCode,
)
from app.db import format_utc, parse_utc, utc_now
from app.errors import ServiceError
from app.schemas import DurationConfig


def generate_share_token() -> str:
    """Generate a high-entropy 32-character alphanumeric share token."""
    return "".join(secrets.choice(SHARE_TOKEN_CHARSET) for _ in range(SHARE_TOKEN_LENGTH))


def generate_access_code() -> str:
    """Generate an unambiguous 8-character access code formatted as XXXX-XXXX."""
    raw = "".join(secrets.choice(ACCESS_CODE_CHARSET) for _ in range(ACCESS_CODE_LENGTH))
    return f"{raw[:ACCESS_CODE_GROUP_SIZE]}-{raw[ACCESS_CODE_GROUP_SIZE:]}"


def normalize_access_code(code: str) -> str:
    """Strip formatting separators and uppercase an access code for comparison."""
    return "".join(ch for ch in code.upper() if ch.isalnum())


def hash_secret(value: str) -> str:
    """Return a 64-char lowercase SHA-256 hex digest."""
    return hashlib.sha256(value.encode("utf-8")).hexdigest()


def verify_secret(raw_value: str, expected_hash: str) -> bool:
    """Constant-time verification of a raw secret against a SHA-256 hex digest."""
    return hmac.compare_digest(hash_secret(raw_value), expected_hash)


def compute_duration_hours(duration_config: DurationConfig) -> int:
    """Validate duration bounds (1h..30d) and return total hours."""
    hours = duration_config.total_hours()
    if hours < MIN_DURATION_HOURS or hours > MAX_DURATION_HOURS:
        raise ServiceError(
            ErrorCode.INVALID_DURATION,
            f"Pass duration must be between {MIN_DURATION_HOURS} hour and {MAX_DURATION_HOURS} hours (30 days).",
            400,
        )
    return hours


def compute_expires_at(from_dt: datetime, duration_config: DurationConfig) -> datetime:
    """Calculate expiry timestamp capped at MAX_DURATION_HOURS from from_dt."""
    hours = compute_duration_hours(duration_config)
    return from_dt + timedelta(hours=hours)


def is_within_grace_window(created_at: str | datetime, now: datetime | None = None) -> bool:
    """Return True if now <= created_at + OTP_GRACE_MINUTES (applies to any device)."""
    current = now or utc_now()
    created_dt = parse_utc(created_at)
    grace_until = created_dt + timedelta(minutes=OTP_GRACE_MINUTES)
    return current <= grace_until


def evaluate_unlock_window(
    created_at: str | datetime,
    unlocked_at: str | datetime | None,
    now: datetime | None = None,
) -> tuple[bool, datetime]:
    """Return (is_unlocked, unlocked_until) using created_at grace and last unlocked_at."""
    current = now or utc_now()
    grace_until = parse_utc(created_at) + timedelta(minutes=OTP_GRACE_MINUTES)
    if unlocked_at:
        session_until = parse_utc(unlocked_at) + timedelta(minutes=OTP_GRACE_MINUTES)
        effective_until = max(grace_until, session_until)
    else:
        effective_until = grace_until
    return current <= effective_until, effective_until


def create_device_session_token(
    grant_id: str,
    profile_id: str,
    unlocked_at: datetime | None = None,
) -> str:
    """Sign a doctor portal device session JWT carrying unlock timestamp and scope."""
    now = utc_now()
    unlock_dt = unlocked_at or now
    payload = {
        "grant_id": grant_id,
        "profile_id": profile_id,
        "scope": DOCTOR_PORTAL_SCOPE,
        "unlocked_at": format_utc(unlock_dt),
        "iat": int(now.timestamp()),
    }
    return jwt.encode(payload, settings.portal_session_secret, algorithm=settings.jwt_algorithm)


class VerifyRateLimiter:
    """Sliding-window brute-force limiter keyed by (grant/token key, client IP)."""

    def __init__(
        self,
        max_attempts: int = MAX_VERIFY_ATTEMPTS,
        window_minutes: int = VERIFY_WINDOW_MINUTES,
    ) -> None:
        self.max_attempts = max_attempts
        self.window = timedelta(minutes=window_minutes)
        self._lock = threading.Lock()
        self._failures: dict[tuple[str, str], list[datetime]] = {}

    def _prune(self, bucket_key: tuple[str, str], now: datetime) -> list[datetime]:
        cutoff = now - self.window
        recent = [ts for ts in self._failures.get(bucket_key, []) if ts > cutoff]
        if recent:
            self._failures[bucket_key] = recent
        else:
            self._failures.pop(bucket_key, None)
        return recent

    def check_allowed(self, key: str, ip_address: str, now: datetime | None = None) -> None:
        current = now or utc_now()
        bucket_key = (key, ip_address)
        with self._lock:
            recent = self._prune(bucket_key, current)
            if len(recent) >= self.max_attempts:
                retry_after = max(1, math.ceil((recent[0] + self.window - current).total_seconds()))
                raise ServiceError(
                    ErrorCode.RATE_LIMITED,
                    "Too many failed access code attempts. Please try again later.",
                    429,
                    details={"retry_after_seconds": retry_after},
                )

    def record_failure(self, key: str, ip_address: str, now: datetime | None = None) -> int:
        current = now or utc_now()
        bucket_key = (key, ip_address)
        with self._lock:
            recent = self._prune(bucket_key, current)
            recent.append(current)
            self._failures[bucket_key] = recent
            return max(0, self.max_attempts - len(recent))

    def clear(self, key: str, ip_address: str) -> None:
        with self._lock:
            self._failures.pop((key, ip_address), None)

    def reset_all(self) -> None:
        with self._lock:
            self._failures.clear()


rate_limiter = VerifyRateLimiter()
