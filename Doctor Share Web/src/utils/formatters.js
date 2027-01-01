import {
  BIOMARKER_STATUS,
  LIMITS,
  ROUTES,
  UI_TEXT,
} from '../constants.js';

export function formatCountdown(isoString, nowMs = Date.now()) {
  if (!isoString) return UI_TEXT.NOT_AVAILABLE;
  const targetMs = Date.parse(isoString);
  if (Number.isNaN(targetMs)) return UI_TEXT.NOT_AVAILABLE;

  const remainingMs = Math.max(0, targetMs - nowMs);
  if (remainingMs === 0) return '00:00';

  const totalSeconds = Math.floor(remainingMs / 1000);
  const days = Math.floor(totalSeconds / 86400);
  const hours = Math.floor((totalSeconds % 86400) / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  const seconds = totalSeconds % 60;

  const pad = (value) => String(value).padStart(2, '0');
  if (days > 0) return `${days}d ${hours}h ${pad(minutes)}m`;
  if (hours > 0) return `${hours}h ${pad(minutes)}m ${pad(seconds)}s`;
  return `${pad(minutes)}:${pad(seconds)}`;
}

export function isExpiringSoon(isoString, nowMs = Date.now()) {
  if (!isoString) return false;
  const targetMs = Date.parse(isoString);
  if (Number.isNaN(targetMs)) return false;
  const remainingMs = targetMs - nowMs;
  return remainingMs > 0 && remainingMs <= LIMITS.EXPIRING_SOON_WINDOW_MS;
}

export function isTimestampPassed(isoString, nowMs = Date.now()) {
  if (!isoString) return false;
  const targetMs = Date.parse(isoString);
  if (Number.isNaN(targetMs)) return false;
  return nowMs >= targetMs;
}

export function formatFileSize(bytes) {
  if (typeof bytes !== 'number' || !Number.isFinite(bytes) || bytes < 0) {
    return UI_TEXT.NOT_AVAILABLE;
  }
  if (bytes < 1024) return `${bytes} B`;
  const kb = bytes / 1024;
  if (kb < 1024) return `${kb.toFixed(kb >= 100 ? 0 : 1)} KB`;
  const mb = kb / 1024;
  return `${mb.toFixed(1)} MB`;
}

export function formatDate(isoString) {
  if (!isoString) return UI_TEXT.NOT_AVAILABLE;
  const date = new Date(isoString);
  if (Number.isNaN(date.getTime())) return String(isoString);
  return new Intl.DateTimeFormat('en-GB', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  }).format(date);
}

export function formatDateTime(isoString) {
  if (!isoString) return UI_TEXT.NOT_AVAILABLE;
  const date = new Date(isoString);
  if (Number.isNaN(date.getTime())) return String(isoString);
  return new Intl.DateTimeFormat('en-GB', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  }).format(date);
}

export function normalizeAccessCode(rawValue) {
  if (!rawValue) return '';
  return String(rawValue)
    .toUpperCase()
    .replace(/[^A-Z0-9]/g, '')
    .slice(0, LIMITS.ACCESS_CODE_LENGTH);
}

export function formatAccessCode(rawValue) {
  const clean = normalizeAccessCode(rawValue);
  if (clean.length <= 4) return clean;
  return `${clean.slice(0, 4)}-${clean.slice(4)}`;
}

export function extractTokenFromPathname(pathname) {
  if (!pathname || !pathname.startsWith(ROUTES.TOKEN_PREFIX)) return null;
  const rawToken = pathname.slice(ROUTES.TOKEN_PREFIX.length).split('/')[0];
  if (!rawToken) return null;
  try {
    return decodeURIComponent(rawToken).trim() || null;
  } catch {
    return rawToken.trim() || null;
  }
}

export function extractTokenFromInput(rawInput) {
  const trimmed = String(rawInput || '').trim();
  if (!trimmed) return '';

  try {
    const parsedUrl = new URL(trimmed);
    const fromPath = extractTokenFromPathname(parsedUrl.pathname);
    if (fromPath) return fromPath;
  } catch {
    // Plain token or relative path
  }

  const drIndex = trimmed.indexOf(ROUTES.TOKEN_PREFIX);
  if (drIndex >= 0) {
    const segment = trimmed
      .slice(drIndex + ROUTES.TOKEN_PREFIX.length)
      .split(/[/?#]/)[0];
    if (segment) return segment.trim();
  }

  return trimmed.split(/[/?#]/)[0].trim();
}

export function normalizeBiomarkerStatus(rawStatus) {
  const value = String(rawStatus || '').trim().toLowerCase();
  if (value === 'normal' || value === 'in_range' || value === 'optimal') {
    return BIOMARKER_STATUS.NORMAL;
  }
  if (value === 'low' || value === 'below_range' || value === 'l') {
    return BIOMARKER_STATUS.LOW;
  }
  if (value === 'high' || value === 'above_range' || value === 'h') {
    return BIOMARKER_STATUS.HIGH;
  }
  if (value === 'critical' || value === 'abnormal' || value === 'panic') {
    return BIOMARKER_STATUS.CRITICAL;
  }
  return BIOMARKER_STATUS.UNKNOWN;
}

export function isAbnormalBiomarker(biomarker) {
  const status = normalizeBiomarkerStatus(biomarker?.status);
  return (
    status === BIOMARKER_STATUS.LOW ||
    status === BIOMARKER_STATUS.HIGH ||
    status === BIOMARKER_STATUS.CRITICAL
  );
}

export function formatReferenceRange(biomarker) {
  if (biomarker?.reference_range) return String(biomarker.reference_range);
  const hasMin = typeof biomarker?.ref_min === 'number';
  const hasMax = typeof biomarker?.ref_max === 'number';
  if (hasMin && hasMax) return `${biomarker.ref_min} - ${biomarker.ref_max}`;
  if (hasMin) return `>= ${biomarker.ref_min}`;
  if (hasMax) return `<= ${biomarker.ref_max}`;
  return UI_TEXT.NOT_AVAILABLE;
}

export function formatBiomarkerValue(biomarker) {
  if (biomarker?.value_raw !== undefined && biomarker?.value_raw !== null && biomarker?.value_raw !== '') {
    return String(biomarker.value_raw);
  }
  if (typeof biomarker?.value_numeric === 'number') {
    return String(biomarker.value_numeric);
  }
  return UI_TEXT.NOT_AVAILABLE;
}

export function extractFileNameFromDisposition(headerValue, fallbackName) {
  if (!headerValue) return fallbackName;
  const utfMatch = headerValue.match(/filename\*=UTF-8''([^;]+)/i);
  if (utfMatch?.[1]) {
    try {
      return decodeURIComponent(utfMatch[1].trim());
    } catch {
      return utfMatch[1].trim();
    }
  }
  const asciiMatch = headerValue.match(/filename="?([^";]+)"?/i);
  if (asciiMatch?.[1]) return asciiMatch[1].trim();
  return fallbackName;
}
