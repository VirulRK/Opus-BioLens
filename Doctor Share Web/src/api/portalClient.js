import { API_BASE_URL, API_PATHS, ERROR_CODES } from '../constants.js';
import { extractFileNameFromDisposition } from '../utils/formatters.js';

export class PortalApiError extends Error {
  constructor({ code, status, message, details = null }) {
    super(message || code || 'Request failed');
    this.name = 'PortalApiError';
    this.code = code || ERROR_CODES.NETWORK_ERROR;
    this.status = status || 0;
    this.details = details;
  }
}

async function parseErrorResponse(response) {
  let payload = null;
  try {
    payload = await response.json();
  } catch {
    payload = null;
  }

  const errorField = payload?.error;
  const errorObj =
    errorField && typeof errorField === 'object'
      ? errorField
      : payload?.detail && typeof payload.detail === 'object'
      ? payload.detail
      : {};

  const code =
    typeof errorField === 'string' && errorField.trim()
      ? errorField.trim()
      : typeof errorObj.code === 'string'
      ? errorObj.code
      : typeof payload?.code === 'string'
      ? payload.code
      : ERROR_CODES.NETWORK_ERROR;

  const message =
    typeof errorObj.message === 'string'
      ? errorObj.message
      : typeof payload?.message === 'string'
      ? payload.message
      : response.statusText || 'Request failed';

  const details =
    errorObj.details && typeof errorObj.details === 'object'
      ? errorObj.details
      : payload?.details && typeof payload.details === 'object'
      ? payload.details
      : null;

  return new PortalApiError({
    code,
    status: response.status,
    message,
    details,
  });
}

async function requestJson(path, { method = 'GET', body, token, signal } = {}) {
  const headers = {
    Accept: 'application/json',
  };
  if (body !== undefined) {
    headers['Content-Type'] = 'application/json';
  }
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }

  let response;
  try {
    response = await fetch(`${API_BASE_URL}${path}`, {
      method,
      headers,
      body: body !== undefined ? JSON.stringify(body) : undefined,
      signal,
    });
  } catch (err) {
    if (err?.name === 'AbortError') throw err;
    throw new PortalApiError({
      code: ERROR_CODES.NETWORK_ERROR,
      status: 0,
      message: 'Network error',
    });
  }

  if (!response.ok) {
    throw await parseErrorResponse(response);
  }

  return response.json();
}

export async function accessPortal({ token, accessCode = null, signal }) {
  return requestJson(API_PATHS.ACCESS, {
    method: 'POST',
    body: {
      token,
      access_code: accessCode || null,
    },
    signal,
  });
}

export async function syncSessions(sessions, signal) {
  return requestJson(API_PATHS.SYNC, {
    method: 'POST',
    body: {
      sessions: sessions.map((session) => ({
        grant_id: session.grantId,
        device_session_token: session.deviceSessionToken,
      })),
    },
    signal,
  });
}

export async function unlockSession({
  grantId,
  deviceSessionToken,
  accessCode,
  signal,
}) {
  return requestJson(API_PATHS.UNLOCK(grantId), {
    method: 'POST',
    token: deviceSessionToken,
    body: { access_code: accessCode },
    signal,
  });
}

export async function requestExtension({
  grantId,
  deviceSessionToken,
  durationValue,
  durationUnit,
  note,
  signal,
}) {
  return requestJson(API_PATHS.REQUEST_EXTENSION(grantId), {
    method: 'POST',
    token: deviceSessionToken,
    body: {
      duration_value: durationValue,
      duration_unit: durationUnit,
      note: note ? note.trim() : null,
    },
    signal,
  });
}

export async function removeSession({ grantId, deviceSessionToken, signal }) {
  return requestJson(API_PATHS.REMOVE(grantId), {
    method: 'POST',
    token: deviceSessionToken,
    signal,
  });
}

export async function fetchReportFile({
  grantId,
  deviceSessionToken,
  reportId,
  disposition,
  fallbackFileName = 'report',
  signal,
}) {
  let response;
  try {
    response = await fetch(
      `${API_BASE_URL}${API_PATHS.REPORT_FILE(grantId, reportId, disposition)}`,
      {
        method: 'GET',
        headers: {
          Authorization: `Bearer ${deviceSessionToken}`,
        },
        signal,
      }
    );
  } catch (err) {
    if (err?.name === 'AbortError') throw err;
    throw new PortalApiError({
      code: ERROR_CODES.NETWORK_ERROR,
      status: 0,
      message: 'Network error',
    });
  }

  if (!response.ok) {
    throw await parseErrorResponse(response);
  }

  const blob = await response.blob();
  const contentType = response.headers.get('content-type') || blob.type || '';
  const fileName = extractFileNameFromDisposition(
    response.headers.get('content-disposition'),
    fallbackFileName
  );

  return {
    blob,
    contentType,
    fileName,
  };
}
