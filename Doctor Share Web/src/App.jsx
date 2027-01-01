import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  AlertCircle,
  ChevronDown,
  Clock,
  FolderPlus,
  Loader2,
  Lock,
  Plus,
  RefreshCw,
  ShieldOff,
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
import { BioLensLogo } from './components/BioLensLogo.jsx';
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
  STATUS_LABELS,
  STORAGE_KEY,
  UI_TEXT,
} from './constants.js';
import {
  getStorageSnapshot,
  removeActiveSession,
  upsertActiveSession,
} from './storage/deviceSessions.js';
import {
  extractTokenFromPathname,
  formatCountdown,
  formatDateTime,
  getPatientInitials,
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
  const [bundles, setBundles] = useState([]);
  const [expandedGrantId, setExpandedGrantId] = useState(null);

  const [isSyncing, setIsSyncing] = useState(false);
  const [syncError, setSyncError] = useState('');
  const [nowMs, setNowMs] = useState(() => Date.now());

  const [unlockStates, setUnlockStates] = useState({});
  const [busyFileKey, setBusyFileKey] = useState('');
  const [isDownloadingAll, setIsDownloadingAll] = useState(false);
  const [isRemoving, setIsRemoving] = useState(false);
  const [isExtending, setIsExtending] = useState(false);
  const [extendGrantId, setExtendGrantId] = useState(null);

  const [isAddModalOpen, setIsAddModalOpen] = useState(false);
  const [isAddingSession, setIsAddingSession] = useState(false);
  const [addErrorState, setAddErrorState] = useState(null);

  const [viewerDoc, setViewerDoc] = useState(null);
  const viewerUrlRef = useRef(null);
  const [toast, setToast] = useState(null);
  const toastTimerRef = useRef(null);
  const syncedBoundariesRef = useRef(new Set());
  const collapseAfterSyncRef = useRef(false);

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

  const openExtendModal = useCallback((grantId) => {
    setExtendGrantId(grantId);
  }, []);

  const closeExtendModal = useCallback(() => {
    setExtendGrantId(null);
  }, []);

  const collapseSession = useCallback(() => {
    setExpandedGrantId(null);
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
      setExpandedGrantId(null);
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
      setBundles(nextBundles);
      const shouldCollapse = collapseAfterSyncRef.current;
      collapseAfterSyncRef.current = false;
      setExpandedGrantId((prev) => {
        if (nextBundles.length === 1) return nextBundles[0].grant_id;
        if (shouldCollapse) return null;
        if (prev && validGrantIds.has(prev)) return prev;
        return null;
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
        collapseAfterSyncRef.current = nextStore.active.length > 1;
        setExpandedGrantId(
          nextStore.active.length === 1 ? result.bundle.grant_id : null
        );
        setBundles((prev) => [
          result.bundle,
          ...prev.filter((item) => item.grant_id !== result.bundle.grant_id),
        ]);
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
      collapseAfterSyncRef.current = nextStore.active.length > 1;
      setExpandedGrantId(
        nextStore.active.length === 1 ? result.bundle.grant_id : null
      );
      setBundles((prev) => [
        result.bundle,
        ...prev.filter((item) => item.grant_id !== result.bundle.grant_id),
      ]);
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
              showToast(UI_TEXT.FILE_ARCHIVED_ERROR, 'error');
            } else {
              runSync(sessions);
              showToast(UI_TEXT.GRANT_EXPIRED, 'error');
            }
            return;
          }
          if (error.code === ERROR_CODES.SESSION_LOCKED || error.status === 403) {
            runSync(sessions);
            showToast(UI_TEXT.UNLOCK_REQUIRED_TITLE, 'error');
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

  const handleDownloadAll = useCallback(
    async (bundle) => {
      const deviceSessionToken = sessionTokenMap.get(bundle.grant_id);
      if (!deviceSessionToken) return;

      const availableReports = (Array.isArray(bundle.reports) ? bundle.reports : []).filter(
        (report) =>
          Boolean(report.original_file?.available) &&
          !Boolean(report.original_file?.archived_after_retention)
      );
      if (availableReports.length === 0) return;

      setIsDownloadingAll(true);
      let downloadedCount = 0;

      try {
        for (const report of availableReports) {
          const fallbackName = report.original_file?.file_name || report.title || 'report';
          const { blob, fileName: resolvedName } = await fetchReportFile({
            grantId: bundle.grant_id,
            deviceSessionToken,
            reportId: report.id,
            disposition: FILE_DISPOSITION.ATTACHMENT,
            fallbackFileName: fallbackName,
          });
          const objectUrl = URL.createObjectURL(blob);
          const link = document.createElement('a');
          link.href = objectUrl;
          link.download = resolvedName || fallbackName;
          document.body.appendChild(link);
          link.click();
          link.remove();
          window.setTimeout(() => URL.revokeObjectURL(objectUrl), 1000);
          downloadedCount += 1;
        }
        showToast(UI_TEXT.DOWNLOADED_ALL(downloadedCount), 'success');
      } catch (error) {
        if (error instanceof PortalApiError && error.status === 403) {
          runSync(sessions);
          showToast(UI_TEXT.UNLOCK_REQUIRED_TITLE, 'error');
        } else if (error instanceof PortalApiError && error.status === 410) {
          if (error.code === ERROR_CODES.ORIGINAL_FILE_ARCHIVED) {
            showToast(UI_TEXT.FILE_ARCHIVED_ERROR, 'error');
          } else {
            runSync(sessions);
            showToast(UI_TEXT.GRANT_EXPIRED, 'error');
          }
        } else if (downloadedCount > 0) {
          showToast(UI_TEXT.DOWNLOADED_ALL(downloadedCount), 'success');
        } else {
          showToast(UI_TEXT.DOWNLOAD_ALL_ERROR, 'error');
        }
      } finally {
        setIsDownloadingAll(false);
      }
    },
    [sessionTokenMap, showToast, runSync, sessions]
  );

  const extendBundle = useMemo(
    () => bundles.find((bundle) => bundle.grant_id === extendGrantId) || null,
    [bundles, extendGrantId]
  );

  const handleExtendSubmit = async ({ durationValue, durationUnit, note }) => {
    if (!extendBundle) return;
    const deviceSessionToken = sessionTokenMap.get(extendBundle.grant_id);
    if (!deviceSessionToken) return;

    setIsExtending(true);
    try {
      const result = await requestExtension({
        grantId: extendBundle.grant_id,
        deviceSessionToken,
        durationValue,
        durationUnit,
        note,
      });
      setBundles((prev) =>
        prev.map((bundle) =>
          bundle.grant_id === extendBundle.grant_id
            ? { ...bundle, extension_request: result.extension_request }
            : bundle
        )
      );
      setExtendGrantId(null);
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
      if (!alreadyRevoked && deviceSessionToken) {
        await apiRemoveSession({
          grantId: bundle.grant_id,
          deviceSessionToken,
        });
      }

      const nextStore = removeActiveSession(bundle.grant_id);
      const nextBundles = bundles.filter((item) => item.grant_id !== bundle.grant_id);
      setSessions(nextStore.active);
      setBundles(nextBundles);
      setExpandedGrantId(nextBundles.length === 1 ? nextBundles[0].grant_id : null);
      showToast(UI_TEXT.SESSION_REMOVED, 'success');
    } catch (error) {
      // If server reports grant is already revoked/removed (410), clean up locally.
      if (error instanceof PortalApiError && error.status === 410) {
        const nextStore = removeActiveSession(bundle.grant_id);
        const nextBundles = bundles.filter((item) => item.grant_id !== bundle.grant_id);
        setSessions(nextStore.active);
        setBundles(nextBundles);
        setExpandedGrantId(nextBundles.length === 1 ? nextBundles[0].grant_id : null);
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
      const nextBundles = [
        result.bundle,
        ...bundles.filter((item) => item.grant_id !== result.bundle.grant_id),
      ];
      setSessions(nextStore.active);
      setBundles(nextBundles);
      setExpandedGrantId(nextBundles.length === 1 ? result.bundle.grant_id : null);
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

  return (
    <div className="portal-app">
      <header className="topbar">
        <div className="topbar-inner">
          <div className="brand-group">
            <span className="brand-mark" aria-hidden="true">
              <BioLensLogo size={28} />
            </span>
            <span className="brand-title">{UI_TEXT.APP_NAME}</span>
          </div>

          {!routeToken && (
            <div className="topbar-meta">
              <button
                type="button"
                className="btn btn-primary"
                onClick={openAddModal}
              >
                <Plus size={16} strokeWidth={2} aria-hidden="true" />
                <span>{UI_TEXT.ADD_SESSION}</span>
              </button>
            </div>
          )}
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
        ) : isSyncing && bundles.length === 0 ? (
          <section className="card state-card" aria-live="polite">
            <Loader2 size={28} strokeWidth={1.75} className="spinner" aria-hidden="true" />
            <h1>{UI_TEXT.LOADING}</h1>
          </section>
        ) : syncError && bundles.length === 0 ? (
          <section className="card state-card" role="alert">
            <AlertCircle size={28} strokeWidth={1.75} color="var(--bl-error)" aria-hidden="true" />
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
        ) : bundles.length === 0 ? (
          <section className="card state-card">
            <div className="state-icon" aria-hidden="true">
              <FolderPlus size={28} strokeWidth={1.75} />
            </div>
            <h1>{UI_TEXT.NO_SESSIONS_TITLE}</h1>
          </section>
        ) : (
          <div className="session-stack">
            {bundles.map((bundle) => {
              const isMulti = bundles.length > 1;
              const isExpanded = !isMulti || expandedGrantId === bundle.grant_id;

              if (isExpanded) {
                return (
                  <SessionBundleView
                    key={bundle.grant_id}
                    bundle={bundle}
                    nowMs={nowMs}
                    unlockState={unlockStates[bundle.grant_id]}
                    busyFileKey={busyFileKey}
                    isDownloadingAll={isDownloadingAll}
                    isRemoving={isRemoving}
                    onUnlock={handleUnlockSession}
                    onOpenExtendModal={openExtendModal}
                    onRemoveSession={handleRemoveSession}
                    onFileAction={handleFileAction}
                    onDownloadAll={handleDownloadAll}
                    onCollapse={isMulti ? collapseSession : undefined}
                  />
                );
              }

              const patient = bundle.patient || {};
              const patientTitle =
                patient.full_name || bundle.session_name || UI_TEXT.PATIENT_LABEL;
              const isActive = bundle.status === SESSION_STATUS.ACTIVE;
              const isLocked = bundle.status === SESSION_STATUS.LOCKED_OTP_REQUIRED;
              const isExpired = bundle.status === SESSION_STATUS.EXPIRED;
              const expiringSoon = isActive && isExpiringSoon(bundle.expires_at, nowMs);
              const facts = [
                patient.gender,
                patient.age_bracket,
                patient.blood_type,
                patient.weight,
              ].filter(Boolean);

              const badgeClass = isLocked
                ? 'pill pill-brand'
                : isExpired
                ? 'pill pill-muted'
                : 'pill pill-danger';
              const BadgeIcon = isLocked ? Lock : isExpired ? Clock : ShieldOff;

              return (
                <button
                  key={bundle.grant_id}
                  type="button"
                  className="card collapsed-session-card"
                  aria-expanded="false"
                  onClick={() => setExpandedGrantId(bundle.grant_id)}
                >
                  <div className="collapsed-session-left">
                    <span className="collapsed-avatar" aria-hidden="true">
                      {getPatientInitials(patientTitle)}
                    </span>
                    <div className="collapsed-session-main">
                      <span className="collapsed-session-name">{patientTitle}</span>
                      {isActive ? (
                        facts.length > 0 && (
                          <ul className="collapsed-patient-line">
                            {facts.map((fact, idx) => (
                              <li key={`${fact}-${idx}`} className="tabular">
                                {fact}
                              </li>
                            ))}
                          </ul>
                        )
                      ) : (
                        <div>
                          <span className={badgeClass}>
                            <BadgeIcon size={12} strokeWidth={2} aria-hidden="true" />
                            <span>{STATUS_LABELS[bundle.status] || bundle.status}</span>
                          </span>
                        </div>
                      )}
                    </div>
                  </div>

                  <div className="collapsed-session-right">
                    {isActive && bundle.expires_at && (
                      <span
                        className={`collapsed-session-expires tabular ${
                          expiringSoon ? 'is-expiring' : ''
                        }`}
                      >
                        {expiringSoon
                          ? formatCountdown(bundle.expires_at, nowMs)
                          : formatDateTime(bundle.expires_at)}
                      </span>
                    )}
                    <span className="collapsed-chevron-badge" aria-hidden="true">
                      <ChevronDown size={20} strokeWidth={2} />
                    </span>
                  </div>
                </button>
              );
            })}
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
        isOpen={Boolean(extendGrantId)}
        patientName={extendBundle?.patient?.full_name}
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
