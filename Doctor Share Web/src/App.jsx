import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  AlertCircle,
  Clock,
  FolderPlus,
  Loader2,
  Printer,
  RefreshCw,
  ShieldCheck,
} from 'lucide-react';
import {
  accessPortal,
  fetchReportFile,
  PortalApiError,
  removeSession as apiRemoveSession,
  requestExtension,
  syncSessions,
  unlockSession,
} from './api/portalClient.js';
import { AccessCodeGate } from './components/AccessCodeGate.jsx';
import { AddSessionModal } from './components/AddSessionModal.jsx';
import { BundleSidebar } from './components/BundleSidebar.jsx';
import { DeletedSessionsView } from './components/DeletedSessionsView.jsx';
import { DocumentViewerModal } from './components/DocumentViewerModal.jsx';
import { ExtendTimeModal } from './components/ExtendTimeModal.jsx';
import { SessionBundleView } from './components/SessionBundleView.jsx';
import { Toast } from './components/Toast.jsx';
import {
  ERROR_CODES,
  FILE_DISPOSITION,
  LIMITS,
  ROUTES,
  SESSION_STATUS,
  STORAGE_KEY,
  TABS,
  UI_TEXT,
} from './constants.js';
import {
  clearDeletedSessions,
  getStorageSnapshot,
  moveSessionToDeleted,
  removeActiveSession,
  upsertActiveSession,
} from './storage/deviceSessions.js';
import {
  extractTokenFromPathname,
  formatCountdown,
  isExpiringSoon,
  isTimestampPassed,
} from './utils/formatters.js';

function mapAccessError(error) {
  if (error instanceof PortalApiError) {
    if (error.code === ERROR_CODES.GRANT_NOT_FOUND || error.status === 404) {
      return { message: UI_TEXT.GRANT_NOT_FOUND, terminal: true };
    }
    if (error.code === ERROR_CODES.GRANT_EXPIRED) {
      return { message: UI_TEXT.GRANT_EXPIRED, terminal: true };
    }
    if (error.code === ERROR_CODES.GRANT_REVOKED) {
      const reason = error.details?.reason;
      return {
        message:
          reason === 'removed_by_doctor'
            ? UI_TEXT.GRANT_REMOVED_DOCTOR
            : UI_TEXT.GRANT_REVOKED_PATIENT,
        terminal: true,
      };
    }
    if (error.code === ERROR_CODES.RATE_LIMITED || error.status === 429) {
      return { message: UI_TEXT.RATE_LIMITED, rateLimited: true };
    }
    if (error.code === ERROR_CODES.INVALID_ACCESS_CODE || error.status === 401) {
      return {
        message: UI_TEXT.INVALID_CODE,
        remainingAttempts:
          typeof error.details?.remaining_attempts === 'number'
            ? error.details.remaining_attempts
            : undefined,
      };
    }
    if (error.code === ERROR_CODES.ACCESS_CODE_REQUIRED || error.status === 403) {
      return {
        message: UI_TEXT.ACCESS_CODE_GATE_TITLE,
        requireCode: true,
        sessionName: error.details?.session_name || '',
        patientName: error.details?.patient_name || '',
      };
    }
  }
  return { message: UI_TEXT.SYNC_ERROR };
}

function redirectToCleanPortal() {
  if (window.location.pathname !== ROUTES.PORTAL) {
    window.history.replaceState(null, '', ROUTES.PORTAL);
  }
}

export function App() {
  const [routeToken, setRouteToken] = useState(() =>
    extractTokenFromPathname(window.location.pathname)
  );
  const [gateState, setGateState] = useState(null);
  const [tokenError, setTokenError] = useState(null);
  const [isOpeningToken, setIsOpeningToken] = useState(() =>
    Boolean(extractTokenFromPathname(window.location.pathname))
  );

  const [sessions, setSessions] = useState(() => getStorageSnapshot().active);
  const [deletedItems, setDeletedItems] = useState(() => getStorageSnapshot().deleted);
  const [bundles, setBundles] = useState([]);
  const [selectedGrantId, setSelectedGrantId] = useState(null);
  const [activeTab, setActiveTab] = useState(TABS.SESSIONS);

  const [isSyncing, setIsSyncing] = useState(false);
  const [syncError, setSyncError] = useState('');
  const [nowMs, setNowMs] = useState(() => Date.now());

  const [unlockStates, setUnlockStates] = useState({});
  const [busyFileKey, setBusyFileKey] = useState('');
  const [isRemoving, setIsRemoving] = useState(false);
  const [isExtending, setIsExtending] = useState(false);
  const [isExtendModalOpen, setIsExtendModalOpen] = useState(false);

  const [isAddModalOpen, setIsAddModalOpen] = useState(false);
  const [isAddingSession, setIsAddingSession] = useState(false);
  const [addErrorState, setAddErrorState] = useState(null);

  const [viewerDoc, setViewerDoc] = useState(null);
  const viewerUrlRef = useRef(null);
  const [toast, setToast] = useState(null);
  const toastTimerRef = useRef(null);
  const syncedBoundariesRef = useRef(new Set());

  const showToast = useCallback((message, variant = 'info') => {
    setToast({ message, variant });
    if (toastTimerRef.current) {
      window.clearTimeout(toastTimerRef.current);
    }
    toastTimerRef.current = window.setTimeout(() => {
      setToast(null);
      toastTimerRef.current = null;
    }, LIMITS.TOAST_DURATION_MS);
  }, []);

  const dismissToast = useCallback(() => {
    if (toastTimerRef.current) {
      window.clearTimeout(toastTimerRef.current);
      toastTimerRef.current = null;
    }
    setToast(null);
  }, []);

  const closeViewer = useCallback(() => {
    if (viewerUrlRef.current) {
      URL.revokeObjectURL(viewerUrlRef.current);
      viewerUrlRef.current = null;
    }
    setViewerDoc(null);
  }, []);

  const openExtendModal = useCallback(() => {
    setIsExtendModalOpen(true);
  }, []);

  const closeExtendModal = useCallback(() => {
    setIsExtendModalOpen(false);
  }, []);

  const openAddModal = useCallback(() => {
    setAddErrorState(null);
    setIsAddModalOpen(true);
  }, []);

  const closeAddModal = useCallback(() => {
    setIsAddModalOpen(false);
    setAddErrorState(null);
  }, []);

  useEffect(() => {
    return () => {
      if (viewerUrlRef.current) {
        URL.revokeObjectURL(viewerUrlRef.current);
        viewerUrlRef.current = null;
      }
      if (toastTimerRef.current) {
        window.clearTimeout(toastTimerRef.current);
      }
    };
  }, []);

  const sessionTokenMap = useMemo(() => {
    const map = new Map();
    sessions.forEach((entry) => map.set(entry.grantId, entry.deviceSessionToken));
    return map;
  }, [sessions]);

  const runSync = useCallback(async (sessionList, signal) => {
    if (!sessionList || sessionList.length === 0) {
      setBundles([]);
      setSelectedGrantId(null);
      setSyncError('');
      setIsSyncing(false);
      return;
    }

    setIsSyncing(true);
    setSyncError('');

    try {
      const response = await syncSessions(sessionList, signal);
      const nextBundles = Array.isArray(response?.bundles) ? response.bundles : [];
      const validGrantIds = new Set(nextBundles.map((bundle) => bundle.grant_id));

      // Gracefully prune stored tokens no longer recognized by the server.
      sessionList.forEach((entry) => {
        if (!validGrantIds.has(entry.grantId)) {
          removeActiveSession(entry.grantId);
        }
      });

      const refreshedStore = getStorageSnapshot();
      setSessions(refreshedStore.active);
      setDeletedItems(refreshedStore.deleted);
      setBundles(nextBundles);
      setSelectedGrantId((prev) => {
        if (prev && validGrantIds.has(prev)) return prev;
        return nextBundles[0]?.grant_id || null;
      });
    } catch (error) {
      if (error?.name === 'AbortError') return;
      setSyncError(UI_TEXT.SYNC_ERROR);
    } finally {
      setIsSyncing(false);
    }
  }, []);

  // Auto-open /dr/:token route (succeeds instantly if inside 10-min grace window).
  useEffect(() => {
    if (!routeToken) return undefined;
    const controller = new AbortController();

    async function openToken() {
      setIsOpeningToken(true);
      setTokenError(null);
      setGateState(null);

      try {
        const result = await accessPortal({
          token: routeToken,
          accessCode: null,
          signal: controller.signal,
        });
        const nextStore = upsertActiveSession({
          grantId: result.bundle.grant_id,
          deviceSessionToken: result.device_session_token,
        });
        setSessions(nextStore.active);
        setDeletedItems(nextStore.deleted);
        setBundles((prev) => {
          const rest = prev.filter((item) => item.grant_id !== result.bundle.grant_id);
          return [result.bundle, ...rest];
        });
        setSelectedGrantId(result.bundle.grant_id);
        setActiveTab(TABS.SESSIONS);
        setRouteToken(null);
        setGateState(null);
        redirectToCleanPortal();
        showToast(UI_TEXT.SESSION_ADDED, 'success');
      } catch (error) {
        if (error?.name === 'AbortError') return;
        const mapped = mapAccessError(error);
        if (mapped.requireCode) {
          setGateState({
            sessionName: mapped.sessionName,
            patientName: mapped.patientName,
            errorMessage: '',
            remainingAttempts: undefined,
            rateLimited: false,
            isSubmitting: false,
          });
        } else {
          setTokenError(mapped.message);
        }
      } finally {
        setIsOpeningToken(false);
      }
    }

    openToken();
    return () => controller.abort();
  }, [routeToken, showToast]);

  // Initial sync on /dr or / when not opening a token route.
  useEffect(() => {
    if (routeToken) return undefined;
    const controller = new AbortController();
    runSync(getStorageSnapshot().active, controller.signal);
    return () => controller.abort();
  }, [routeToken, runSync]);

  // Cross-tab sync: scanning Patient B in another tab updates open tabs live.
  useEffect(() => {
    const handleStorage = (event) => {
      if (event.key !== STORAGE_KEY) return;
      const snapshot = getStorageSnapshot();
      setSessions(snapshot.active);
      setDeletedItems(snapshot.deleted);
      if (!routeToken) {
        runSync(snapshot.active);
      }
    };
    window.addEventListener('storage', handleStorage);
    return () => window.removeEventListener('storage', handleStorage);
  }, [routeToken, runSync]);

  // Browser back/forward handling for clean /dr URL transitions.
  useEffect(() => {
    const handlePopState = () => {
      setRouteToken(extractTokenFromPathname(window.location.pathname));
    };
    window.addEventListener('popstate', handlePopState);
    return () => window.removeEventListener('popstate', handlePopState);
  }, []);

  // 1-second ticker for active/locked countdown pills.
  const hasTimedBundles = useMemo(
    () =>
      bundles.some(
        (bundle) =>
          bundle.status === SESSION_STATUS.ACTIVE ||
          bundle.status === SESSION_STATUS.LOCKED_OTP_REQUIRED
      ),
    [bundles]
  );

  useEffect(() => {
    if (!hasTimedBundles) return undefined;
    const intervalId = window.setInterval(() => {
      setNowMs(Date.now());
    }, LIMITS.CLOCK_TICK_MS);
    return () => window.clearInterval(intervalId);
  }, [hasTimedBundles]);

  // Re-sync once when an active session hits its expiry or 10-min unlock boundary.
  useEffect(() => {
    if (routeToken || sessions.length === 0 || bundles.length === 0) return;

    let shouldSync = false;
    bundles.forEach((bundle) => {
      if (bundle.status === SESSION_STATUS.ACTIVE && bundle.unlocked_until) {
        const key = `unlock:${bundle.grant_id}:${bundle.unlocked_until}`;
        if (!syncedBoundariesRef.current.has(key) && isTimestampPassed(bundle.unlocked_until, nowMs)) {
          syncedBoundariesRef.current.add(key);
          shouldSync = true;
        }
      }
      if (
        (bundle.status === SESSION_STATUS.ACTIVE ||
          bundle.status === SESSION_STATUS.LOCKED_OTP_REQUIRED) &&
        bundle.expires_at
      ) {
        const key = `expire:${bundle.grant_id}:${bundle.expires_at}`;
        if (!syncedBoundariesRef.current.has(key) && isTimestampPassed(bundle.expires_at, nowMs)) {
          syncedBoundariesRef.current.add(key);
          shouldSync = true;
        }
      }
    });

    if (shouldSync) {
      runSync(sessions);
    }
  }, [nowMs, bundles, sessions, routeToken, runSync]);

  const handleGateSubmit = async (accessCode) => {
    if (!routeToken) return;
    setGateState((prev) => ({ ...prev, isSubmitting: true }));

    try {
      const result = await accessPortal({ token: routeToken, accessCode });
      const nextStore = upsertActiveSession({
        grantId: result.bundle.grant_id,
        deviceSessionToken: result.device_session_token,
      });
      setSessions(nextStore.active);
      setDeletedItems(nextStore.deleted);
      setBundles((prev) => {
        const rest = prev.filter((item) => item.grant_id !== result.bundle.grant_id);
        return [result.bundle, ...rest];
      });
      setSelectedGrantId(result.bundle.grant_id);
      setActiveTab(TABS.SESSIONS);
      setRouteToken(null);
      setGateState(null);
      redirectToCleanPortal();
      showToast(UI_TEXT.SESSION_ADDED, 'success');
    } catch (error) {
      const mapped = mapAccessError(error);
      if (mapped.terminal) {
        setGateState(null);
        setTokenError(mapped.message);
      } else {
        setGateState((prev) => ({
          ...prev,
          isSubmitting: false,
          errorMessage: mapped.message,
          remainingAttempts: mapped.remainingAttempts,
          rateLimited: Boolean(mapped.rateLimited),
        }));
      }
    }
  };

  const handleUnlockSession = async (grantId, accessCode) => {
    const deviceSessionToken = sessionTokenMap.get(grantId);
    if (!deviceSessionToken) return;

    setUnlockStates((prev) => ({
      ...prev,
      [grantId]: { ...(prev[grantId] || {}), isSubmitting: true },
    }));

    try {
      const result = await unlockSession({
        grantId,
        deviceSessionToken,
        accessCode,
      });
      const nextStore = upsertActiveSession({
        grantId: result.bundle.grant_id,
        deviceSessionToken: result.device_session_token,
      });
      setSessions(nextStore.active);
      setBundles((prev) =>
        prev.map((bundle) =>
          bundle.grant_id === grantId ? result.bundle : bundle
        )
      );
      setUnlockStates((prev) => {
        const next = { ...prev };
        delete next[grantId];
        return next;
      });
      showToast(UI_TEXT.SESSION_UNLOCKED, 'success');
    } catch (error) {
      const mapped = mapAccessError(error);
      if (mapped.terminal) {
        runSync(sessions);
      } else {
        setUnlockStates((prev) => ({
          ...prev,
          [grantId]: {
            isSubmitting: false,
            errorMessage: mapped.message,
            remainingAttempts: mapped.remainingAttempts,
            rateLimited: Boolean(mapped.rateLimited),
          },
        }));
      }
    }
  };

  const handleFileAction = useCallback(
    async ({ grantId, reportId, fileName, disposition }) => {
      const deviceSessionToken = sessionTokenMap.get(grantId);
      if (!deviceSessionToken) return;

      const key = `${grantId}:${reportId}:${disposition}`;
      setBusyFileKey(key);

      try {
        const { blob, contentType, fileName: resolvedName } = await fetchReportFile({
          grantId,
          deviceSessionToken,
          reportId,
          disposition,
          fallbackFileName: fileName,
        });

        const objectUrl = URL.createObjectURL(blob);

        if (disposition === FILE_DISPOSITION.ATTACHMENT) {
          const link = document.createElement('a');
          link.href = objectUrl;
          link.download = resolvedName || fileName || 'report';
          document.body.appendChild(link);
          link.click();
          link.remove();
          window.setTimeout(() => URL.revokeObjectURL(objectUrl), 1000);
        } else {
          if (viewerUrlRef.current) {
            URL.revokeObjectURL(viewerUrlRef.current);
          }
          viewerUrlRef.current = objectUrl;
          setViewerDoc({
            grantId,
            reportId,
            fileName: resolvedName || fileName,
            contentType,
            objectUrl,
          });
        }
      } catch (error) {
        if (error instanceof PortalApiError) {
          if (
            error.code === ERROR_CODES.ORIGINAL_FILE_ARCHIVED ||
            error.status === 410
          ) {
            if (error.code === ERROR_CODES.ORIGINAL_FILE_ARCHIVED) {
              showToast(UI_TEXT.FILE_ARCHIVED_ERROR, 'warning');
            } else {
              runSync(sessions);
              showToast(UI_TEXT.GRANT_EXPIRED, 'warning');
            }
            return;
          }
          if (error.code === ERROR_CODES.SESSION_LOCKED || error.status === 403) {
            runSync(sessions);
            showToast(UI_TEXT.UNLOCK_REQUIRED_TITLE, 'warning');
            return;
          }
        }
        showToast(UI_TEXT.FILE_ERROR, 'error');
      } finally {
        setBusyFileKey('');
      }
    },
    [sessionTokenMap, showToast, runSync, sessions]
  );

  const selectedBundle = useMemo(
    () => bundles.find((bundle) => bundle.grant_id === selectedGrantId) || null,
    [bundles, selectedGrantId]
  );

  const handleExtendSubmit = async ({ durationValue, durationUnit, note }) => {
    if (!selectedBundle) return;
    const deviceSessionToken = sessionTokenMap.get(selectedBundle.grant_id);
    if (!deviceSessionToken) return;

    setIsExtending(true);
    try {
      const result = await requestExtension({
        grantId: selectedBundle.grant_id,
        deviceSessionToken,
        durationValue,
        durationUnit,
        note,
      });
      setBundles((prev) =>
        prev.map((bundle) =>
          bundle.grant_id === selectedBundle.grant_id
            ? { ...bundle, extension_request: result.extension_request }
            : bundle
        )
      );
      setIsExtendModalOpen(false);
      showToast(UI_TEXT.EXTENSION_SENT, 'success');
    } catch (error) {
      if (error instanceof PortalApiError && error.status === 410) {
        runSync(sessions);
      }
      showToast(UI_TEXT.EXTENSION_ERROR, 'error');
    } finally {
      setIsExtending(false);
    }
  };

  const handleRemoveSession = async (bundle) => {
    const deviceSessionToken = sessionTokenMap.get(bundle.grant_id);
    const alreadyRevoked =
      bundle.status === SESSION_STATUS.REVOKED ||
      bundle.status === SESSION_STATUS.REMOVED_BY_DOCTOR;

    setIsRemoving(true);
    try {
      let removedAt = bundle.revoked_at || new Date().toISOString();
      if (!alreadyRevoked && deviceSessionToken) {
        const result = await apiRemoveSession({
          grantId: bundle.grant_id,
          deviceSessionToken,
        });
        removedAt = result?.revoked_at || removedAt;
      }

      const nextStore = moveSessionToDeleted({
        grantId: bundle.grant_id,
        sessionName: bundle.session_name || '',
        patientName: bundle.patient?.full_name || '',
        removedAt,
        reportsCount: bundle.reports_count ?? bundle.reports?.length ?? 0,
      });
      setSessions(nextStore.active);
      setDeletedItems(nextStore.deleted);
      setBundles((prev) => {
        const next = prev.filter((item) => item.grant_id !== bundle.grant_id);
        setSelectedGrantId(next[0]?.grant_id || null);
        return next;
      });
      showToast(UI_TEXT.SESSION_REMOVED, 'success');
    } catch (error) {
      // If server reports grant is already revoked/removed (410), clean up locally.
      if (error instanceof PortalApiError && error.status === 410) {
        const nextStore = moveSessionToDeleted({
          grantId: bundle.grant_id,
          sessionName: bundle.session_name || '',
          patientName: bundle.patient?.full_name || '',
          removedAt: bundle.revoked_at || new Date().toISOString(),
          reportsCount: bundle.reports_count ?? bundle.reports?.length ?? 0,
        });
        setSessions(nextStore.active);
        setDeletedItems(nextStore.deleted);
        setBundles((prev) => {
          const next = prev.filter((item) => item.grant_id !== bundle.grant_id);
          setSelectedGrantId(next[0]?.grant_id || null);
          return next;
        });
        showToast(UI_TEXT.SESSION_REMOVED, 'success');
      } else {
        showToast(UI_TEXT.REMOVE_ERROR, 'error');
      }
    } finally {
      setIsRemoving(false);
    }
  };

  const handleAddSessionSubmit = async ({ token, accessCode }) => {
    setIsAddingSession(true);
    setAddErrorState(null);

    try {
      const result = await accessPortal({ token, accessCode });
      const nextStore = upsertActiveSession({
        grantId: result.bundle.grant_id,
        deviceSessionToken: result.device_session_token,
      });
      setSessions(nextStore.active);
      setDeletedItems(nextStore.deleted);
      setBundles((prev) => {
        const rest = prev.filter((item) => item.grant_id !== result.bundle.grant_id);
        return [result.bundle, ...rest];
      });
      setSelectedGrantId(result.bundle.grant_id);
      setActiveTab(TABS.SESSIONS);
      setIsAddModalOpen(false);
      setAddErrorState(null);
      showToast(UI_TEXT.SESSION_ADDED, 'success');
    } catch (error) {
      const mapped = mapAccessError(error);
      setAddErrorState(mapped);
    } finally {
      setIsAddingSession(false);
    }
  };

  const handleClearDeleted = () => {
    const nextStore = clearDeletedSessions();
    setDeletedItems(nextStore.deleted);
  };

  const showTopCountdown =
    !routeToken &&
    activeTab === TABS.SESSIONS &&
    selectedBundle &&
    (selectedBundle.status === SESSION_STATUS.ACTIVE ||
      selectedBundle.status === SESSION_STATUS.LOCKED_OTP_REQUIRED) &&
    selectedBundle.expires_at;

  const topExpiringSoon =
    showTopCountdown && isExpiringSoon(selectedBundle.expires_at, nowMs);

  return (
    <div className="portal-app">
      <header className="topbar">
        <div className="topbar-inner">
          <div className="brand-group">
            <span className="brand-mark" aria-hidden="true">
              <ShieldCheck size={20} strokeWidth={1.75} />
            </span>
            <span className="brand-title">{UI_TEXT.APP_NAME}</span>
            <span className="pill pill-brand">{UI_TEXT.READ_ONLY}</span>
          </div>

          <div className="topbar-meta">
            {showTopCountdown && (
              <span
                className={`pill pill-timer ${
                  topExpiringSoon ? 'pill-warning' : 'pill-success'
                }`}
                aria-label={`${UI_TEXT.EXPIRES_LABEL} ${formatCountdown(
                  selectedBundle.expires_at,
                  nowMs
                )}`}
              >
                <Clock size={14} strokeWidth={2} aria-hidden="true" />
                <span>{formatCountdown(selectedBundle.expires_at, nowMs)}</span>
              </span>
            )}
            {selectedBundle?.status === SESSION_STATUS.ACTIVE &&
              activeTab === TABS.SESSIONS &&
              !routeToken && (
                <button
                  type="button"
                  className="btn btn-secondary btn-icon no-print"
                  onClick={() => window.print()}
                  aria-label={UI_TEXT.PRINT}
                >
                  <Printer size={16} strokeWidth={1.75} aria-hidden="true" />
                </button>
              )}
          </div>
        </div>
      </header>

      <Toast toast={toast} onDismiss={dismissToast} />

      <main className="portal-main">
        {isOpeningToken ? (
          <section className="card state-card" aria-live="polite">
            <Loader2 size={28} strokeWidth={1.75} className="spinner" aria-hidden="true" />
            <h1>{UI_TEXT.VERIFYING_LINK}</h1>
          </section>
        ) : routeToken && gateState ? (
          <AccessCodeGate
            mode="standalone"
            sessionName={gateState.sessionName}
            patientName={gateState.patientName}
            errorMessage={gateState.errorMessage}
            remainingAttempts={gateState.remainingAttempts}
            isRateLimited={gateState.rateLimited}
            isSubmitting={gateState.isSubmitting}
            onSubmit={handleGateSubmit}
            onCancel={() => {
              setRouteToken(null);
              setGateState(null);
              setTokenError(null);
              redirectToCleanPortal();
            }}
          />
        ) : routeToken && tokenError ? (
          <section className="gate-shell">
            <div className="gate-card">
              <div className="gate-header">
                <div className="gate-icon gate-icon-danger" aria-hidden="true">
                  <AlertCircle size={20} strokeWidth={1.75} />
                </div>
                <h1>{tokenError}</h1>
              </div>
              <div className="gate-actions">
                <button
                  type="button"
                  className="btn btn-primary"
                  onClick={() => {
                    setRouteToken(null);
                    setTokenError(null);
                    redirectToCleanPortal();
                  }}
                >
                  {UI_TEXT.PORTAL_LABEL}
                </button>
              </div>
            </div>
          </section>
        ) : (
          <div className="portal-layout">
            <BundleSidebar
              bundles={bundles}
              deletedCount={deletedItems.length}
              activeTab={activeTab}
              selectedGrantId={selectedGrantId}
              nowMs={nowMs}
              onSelectTab={setActiveTab}
              onSelectGrant={(grantId) => {
                setSelectedGrantId(grantId);
                setActiveTab(TABS.SESSIONS);
              }}
              onOpenAddModal={openAddModal}
            />

            <div className="portal-content">
              {activeTab === TABS.DELETED ? (
                <DeletedSessionsView
                  items={deletedItems}
                  onClear={handleClearDeleted}
                />
              ) : isSyncing && bundles.length === 0 ? (
                <section className="card state-card" aria-live="polite">
                  <Loader2 size={28} strokeWidth={1.75} className="spinner" aria-hidden="true" />
                  <h1>{UI_TEXT.LOADING}</h1>
                </section>
              ) : syncError && bundles.length === 0 ? (
                <section className="card state-card" role="alert">
                  <AlertCircle size={28} strokeWidth={1.75} color="var(--bl-danger-fg)" aria-hidden="true" />
                  <h1>{syncError}</h1>
                  <button
                    type="button"
                    className="btn btn-primary"
                    onClick={() => runSync(getStorageSnapshot().active)}
                  >
                    <RefreshCw size={16} strokeWidth={1.75} aria-hidden="true" />
                    <span>{UI_TEXT.RETRY}</span>
                  </button>
                </section>
              ) : selectedBundle ? (
                <SessionBundleView
                  bundle={selectedBundle}
                  nowMs={nowMs}
                  unlockState={unlockStates[selectedBundle.grant_id]}
                  busyFileKey={busyFileKey}
                  isRemoving={isRemoving}
                  onUnlock={handleUnlockSession}
                  onOpenExtendModal={openExtendModal}
                  onRemoveSession={handleRemoveSession}
                  onFileAction={handleFileAction}
                />
              ) : (
                <section className="card state-card">
                  <FolderPlus size={32} strokeWidth={1.5} color="var(--bl-primary)" aria-hidden="true" />
                  <h1>{UI_TEXT.NO_SESSIONS_TITLE}</h1>
                  <button
                    type="button"
                    className="btn btn-primary"
                    onClick={openAddModal}
                  >
                    <FolderPlus size={16} strokeWidth={1.75} aria-hidden="true" />
                    <span>{UI_TEXT.ADD_SESSION}</span>
                  </button>
                </section>
              )}
            </div>
          </div>
        )}
      </main>

      <DocumentViewerModal
        documentState={viewerDoc}
        onClose={closeViewer}
        onDownload={({ grantId, reportId, fileName }) =>
          handleFileAction({
            grantId,
            reportId,
            fileName,
            disposition: FILE_DISPOSITION.ATTACHMENT,
          })
        }
      />

      <ExtendTimeModal
        isOpen={isExtendModalOpen}
        patientName={selectedBundle?.patient?.full_name}
        isSubmitting={isExtending}
        onClose={closeExtendModal}
        onSubmit={handleExtendSubmit}
      />

      <AddSessionModal
        isOpen={isAddModalOpen}
        isSubmitting={isAddingSession}
        errorState={addErrorState}
        onClose={closeAddModal}
        onSubmit={handleAddSessionSubmit}
      />
    </div>
  );
}

export default App;
