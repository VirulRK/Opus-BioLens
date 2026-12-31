export const API_BASE_URL = (
  import.meta.env.VITE_API_BASE_URL || 'http://localhost:8001'
).replace(/\/+$/, '');

export const ROUTES = {
  ROOT: '/',
  PORTAL: '/dr',
  TOKEN_PREFIX: '/dr/',
};

export const STORAGE_KEY = 'biolens_dr_sessions_v1';

export const API_PATHS = {
  ACCESS: '/portal/access',
  SYNC: '/portal/sessions/sync',
  UNLOCK: (grantId) => `/portal/sessions/${encodeURIComponent(grantId)}/unlock`,
  REPORT_FILE: (grantId, reportId, disposition) =>
    `/portal/sessions/${encodeURIComponent(grantId)}/reports/${encodeURIComponent(
      reportId
    )}/file?disposition=${encodeURIComponent(disposition)}`,
  REQUEST_EXTENSION: (grantId) =>
    `/portal/sessions/${encodeURIComponent(grantId)}/request-extension`,
  REMOVE: (grantId) => `/portal/sessions/${encodeURIComponent(grantId)}/remove`,
};

export const SESSION_STATUS = {
  ACTIVE: 'active',
  LOCKED_OTP_REQUIRED: 'locked_otp_required',
  EXPIRED: 'expired',
  REVOKED: 'revoked',
  REMOVED_BY_DOCTOR: 'removed_by_doctor',
};

export const STATUS_LABELS = {
  [SESSION_STATUS.ACTIVE]: 'Active',
  [SESSION_STATUS.LOCKED_OTP_REQUIRED]: 'Locked',
  [SESSION_STATUS.EXPIRED]: 'Expired',
  [SESSION_STATUS.REVOKED]: 'Revoked',
  [SESSION_STATUS.REMOVED_BY_DOCTOR]: 'Removed',
};

export const BIOMARKER_STATUS = {
  NORMAL: 'normal',
  LOW: 'low',
  HIGH: 'high',
  CRITICAL: 'critical',
  UNKNOWN: 'unknown',
};

export const BIOMARKER_STATUS_LABELS = {
  [BIOMARKER_STATUS.NORMAL]: 'Normal',
  [BIOMARKER_STATUS.LOW]: 'Low',
  [BIOMARKER_STATUS.HIGH]: 'High',
  [BIOMARKER_STATUS.CRITICAL]: 'Critical',
  [BIOMARKER_STATUS.UNKNOWN]: 'Recorded',
};

export const ERROR_CODES = {
  ACCESS_CODE_REQUIRED: 'access_code_required',
  INVALID_ACCESS_CODE: 'invalid_access_code',
  RATE_LIMITED: 'rate_limited',
  GRANT_NOT_FOUND: 'grant_not_found',
  GRANT_REVOKED: 'grant_revoked',
  GRANT_EXPIRED: 'grant_expired',
  SESSION_LOCKED: 'session_locked',
  ORIGINAL_FILE_ARCHIVED: 'original_file_archived',
  NETWORK_ERROR: 'network_error',
};

export const EXTENSION_PRESETS = [
  { id: '1h', label: '+1 Hour', durationValue: 1, durationUnit: 'Hours' },
  { id: '24h', label: '+24 Hours', durationValue: 24, durationUnit: 'Hours' },
  { id: '3d', label: '+3 Days', durationValue: 3, durationUnit: 'Days' },
  { id: '7d', label: '+7 Days', durationValue: 7, durationUnit: 'Days' },
];

export const LIMITS = {
  ACCESS_CODE_LENGTH: 8,
  EXTENSION_NOTE_MAX: 240,
  WARNING_WINDOW_MS: 60 * 60 * 1000,
  TOAST_DURATION_MS: 4000,
  CLOCK_TICK_MS: 1000,
  SYNC_DEBOUNCE_MS: 300,
  IMAGE_ZOOM_MIN: 0.5,
  IMAGE_ZOOM_MAX: 3,
  IMAGE_ZOOM_STEP: 0.25,
  DEFAULT_IMAGE_ZOOM: 1,
};

export const FILE_DISPOSITION = {
  INLINE: 'inline',
  ATTACHMENT: 'attachment',
};

export const TABS = {
  SESSIONS: 'sessions',
  DELETED: 'deleted',
};

export const UI_TEXT = {
  APP_NAME: 'BioLens',
  PORTAL_LABEL: 'Doctor Portal',
  READ_ONLY: 'Read-Only',
  LOADING: 'Loading sessions',
  VERIFYING_LINK: 'Opening shared bundle',
  NO_SESSIONS_TITLE: 'No active sessions',
  ADD_SESSION: 'Add Session',
  DELETED_TAB: 'Deleted',
  SESSIONS_TAB: 'Patients',
  CLEAR_DELETED: 'Clear',
  CONFIRM_CLEAR: 'Confirm Clear',
  CANCEL: 'Cancel',
  PRINT: 'Print',
  REQUEST_MORE_TIME: 'Request More Time',
  REMOVE_SESSION: 'Remove Session',
  CONFIRM_REMOVE: 'Confirm Remove',
  MOVE_TO_DELETED: 'Move to Deleted',
  ABNORMAL_ONLY: 'Abnormal Only',
  PATIENT_LABEL: 'Patient',
  GENDER_LABEL: 'Gender',
  AGE_LABEL: 'Age',
  BLOOD_TYPE_LABEL: 'Blood Type',
  SESSION_LABEL: 'Session',
  REPORTS_LABEL: 'Reports',
  EXPIRES_LABEL: 'Expires',
  UNLOCK_WINDOW_LABEL: 'Unlock Window',
  ORIGINAL_DOCUMENT: 'Original Document',
  VIEW_ORIGINAL: 'View Original',
  DOWNLOAD: 'Download',
  ARCHIVED_90D: 'Archived after 90 days',
  FILE_UNAVAILABLE: 'File unavailable',
  EXTRACTED_BIOMARKERS: 'Extracted Biomarkers',
  BIOMARKER_COL: 'Biomarker',
  VALUE_COL: 'Value',
  RANGE_COL: 'Reference Range',
  STATUS_COL: 'Status',
  NO_ABNORMAL_BIOMARKERS: 'No abnormal biomarkers',
  NO_BIOMARKERS: 'No biomarkers recorded',
  UNLOCK_REQUIRED_TITLE: 'Session Locked',
  ACCESS_CODE_GATE_TITLE: 'Enter Access Code',
  ACCESS_CODE_LABEL: '8-character code',
  ACCESS_CODE_PLACEHOLDER: 'XXXX-XXXX',
  UNLOCK_BUTTON: 'Unlock Session',
  VERIFY_BUTTON: 'Open Bundle',
  ATTEMPTS_REMAINING: (count) =>
    `${count} ${count === 1 ? 'attempt' : 'attempts'} remaining`,
  INVALID_CODE: 'Invalid access code',
  RATE_LIMITED: 'Too many attempts. Wait 10 minutes.',
  GRANT_NOT_FOUND: 'Share link not found',
  GRANT_REVOKED_PATIENT: 'Revoked by patient',
  GRANT_REMOVED_DOCTOR: 'Removed from this device',
  GRANT_EXPIRED: 'Access expired',
  EXTEND_MODAL_TITLE: 'Request More Time',
  DURATION_LABEL: 'Duration',
  NOTE_LABEL: 'Note (optional)',
  NOTE_PLACEHOLDER: 'Reason for extension',
  SEND_REQUEST: 'Send Request',
  EXTENSION_PENDING: 'Extension Pending',
  EXTENSION_APPROVED: 'Extension Approved',
  EXTENSION_DECLINED: 'Extension Declined',
  ADD_MODAL_TITLE: 'Add Patient Session',
  SHARE_LINK_LABEL: 'Share link or token',
  SHARE_LINK_PLACEHOLDER: 'https://.../dr/token',
  OPTIONAL_CODE_LABEL: 'Access code (optional)',
  ADD_BUTTON: 'Open Session',
  VIEWER_ZOOM_IN: 'Zoom in',
  VIEWER_ZOOM_OUT: 'Zoom out',
  VIEWER_ZOOM_RESET: 'Reset zoom',
  CLOSE: 'Close',
  DELETED_EMPTY: 'No deleted sessions',
  REMOVED_ON_LABEL: 'Removed',
  EXPIRED_BADGE: 'Expired',
  LOCKED_BADGE: 'Locked',
  REVOKED_BADGE: 'Revoked',
  NO_REPORTS: 'No reports in bundle',
  ABNORMAL_COUNT: (count) => `${count} abnormal`,
  REPORTS_COUNT: (count) => `${count} ${count === 1 ? 'report' : 'reports'}`,
  RETRY: 'Retry',
  SYNC_ERROR: 'Unable to sync sessions',
  FILE_ERROR: 'Unable to load document',
  FILE_ARCHIVED_ERROR: 'Original file archived after 90 days',
  EXTENSION_SENT: 'Extension request sent',
  EXTENSION_ERROR: 'Unable to send request',
  SESSION_REMOVED: 'Session moved to Deleted',
  SESSION_UNLOCKED: 'Session unlocked for 10 min',
  SESSION_ADDED: 'Patient session added',
  REMOVE_ERROR: 'Unable to remove session',
  NOT_AVAILABLE: '—',
  SOURCE_UPLOAD: 'Upload',
  SOURCE_LAB: 'Lab',
  LAB_LABEL: 'Lab',
  DATE_LABEL: 'Date',
  SOURCE_LABEL: 'Source',
};

export const EXTENSION_STATUS_LABELS = {
  pending: UI_TEXT.EXTENSION_PENDING,
  approved: UI_TEXT.EXTENSION_APPROVED,
  declined: UI_TEXT.EXTENSION_DECLINED,
  ignored: UI_TEXT.EXTENSION_PENDING,
};
