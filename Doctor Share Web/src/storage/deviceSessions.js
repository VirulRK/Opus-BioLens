import { STORAGE_KEY } from '../constants.js';

function createEmptyStore() {
  return {
    active: [],
    deleted: [],
  };
}

function sanitizeActiveEntry(entry) {
  if (
    !entry ||
    typeof entry.grantId !== 'string' ||
    !entry.grantId ||
    typeof entry.deviceSessionToken !== 'string' ||
    !entry.deviceSessionToken
  ) {
    return null;
  }
  return {
    grantId: entry.grantId,
    deviceSessionToken: entry.deviceSessionToken,
    savedAt: typeof entry.savedAt === 'string' ? entry.savedAt : new Date().toISOString(),
  };
}

function sanitizeDeletedEntry(entry) {
  if (!entry || typeof entry.grantId !== 'string' || !entry.grantId) {
    return null;
  }
  return {
    grantId: entry.grantId,
    sessionName: typeof entry.sessionName === 'string' ? entry.sessionName : '',
    patientName: typeof entry.patientName === 'string' ? entry.patientName : '',
    removedAt:
      typeof entry.removedAt === 'string' ? entry.removedAt : new Date().toISOString(),
    reportsCount:
      typeof entry.reportsCount === 'number' && Number.isFinite(entry.reportsCount)
        ? entry.reportsCount
        : 0,
  };
}

function readStore() {
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (!raw) return createEmptyStore();
    const parsed = JSON.parse(raw);
    if (!parsed || typeof parsed !== 'object') return createEmptyStore();

    const active = Array.isArray(parsed.active)
      ? parsed.active.map(sanitizeActiveEntry).filter(Boolean)
      : [];
    const deleted = Array.isArray(parsed.deleted)
      ? parsed.deleted.map(sanitizeDeletedEntry).filter(Boolean)
      : [];

    return { active, deleted };
  } catch {
    return createEmptyStore();
  }
}

function writeStore(store) {
  try {
    const payload = {
      active: store.active.map(sanitizeActiveEntry).filter(Boolean),
      deleted: store.deleted.map(sanitizeDeletedEntry).filter(Boolean),
    };
    window.localStorage.setItem(STORAGE_KEY, JSON.stringify(payload));
  } catch {
    // Storage quota or privacy mode fallback: keep app usable in memory.
  }
}

export function getStorageSnapshot() {
  return readStore();
}

export function upsertActiveSession({ grantId, deviceSessionToken }) {
  const store = readStore();
  const nextEntry = sanitizeActiveEntry({
    grantId,
    deviceSessionToken,
    savedAt: new Date().toISOString(),
  });
  if (!nextEntry) return store;

  const remaining = store.active.filter((item) => item.grantId !== grantId);
  const nextStore = {
    active: [nextEntry, ...remaining],
    deleted: store.deleted.filter((item) => item.grantId !== grantId),
  };
  writeStore(nextStore);
  return nextStore;
}

export function removeActiveSession(grantId) {
  const store = readStore();
  const nextStore = {
    active: store.active.filter((item) => item.grantId !== grantId),
    deleted: store.deleted,
  };
  writeStore(nextStore);
  return nextStore;
}

export function moveSessionToDeleted({
  grantId,
  sessionName,
  patientName,
  removedAt,
  reportsCount,
}) {
  const store = readStore();
  const metadata = sanitizeDeletedEntry({
    grantId,
    sessionName,
    patientName,
    removedAt: removedAt || new Date().toISOString(),
    reportsCount,
  });
  const nextStore = {
    active: store.active.filter((item) => item.grantId !== grantId),
    deleted: metadata
      ? [metadata, ...store.deleted.filter((item) => item.grantId !== grantId)]
      : store.deleted,
  };
  writeStore(nextStore);
  return nextStore;
}

export function clearDeletedSessions() {
  const store = readStore();
  const nextStore = {
    active: store.active,
    deleted: [],
  };
  writeStore(nextStore);
  return nextStore;
}
