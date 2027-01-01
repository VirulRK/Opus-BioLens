import { useEffect, useState } from 'react';
import { ChevronDown, Clock, Lock, ShieldOff } from 'lucide-react';
import { LIMITS, SESSION_STATUS, STATUS_LABELS, UI_TEXT } from '../constants.js';
import {
  formatCountdown,
  formatDateTime,
  getPatientInitials,
  isExpiringSoon,
} from '../utils/formatters.js';
import { SessionBundleView } from './SessionBundleView.jsx';

function prefersReducedMotion() {
  return (
    typeof window !== 'undefined' &&
    window.matchMedia?.('(prefers-reduced-motion: reduce)').matches
  );
}

export function SessionAccordionItem({
  bundle,
  isExpanded,
  canCollapse,
  nowMs,
  unlockState,
  busyFileKey,
  isDownloadingAll,
  isRemoving,
  onExpand,
  onCollapse,
  onUnlock,
  onOpenExtendModal,
  onRemoveSession,
  onFileAction,
  onDownloadAll,
}) {
  const [renderedExpanded, setRenderedExpanded] = useState(isExpanded);
  const [isExiting, setIsExiting] = useState(false);

  useEffect(() => {
    if (isExpanded) {
      setIsExiting(false);
      setRenderedExpanded(true);
      return undefined;
    }

    if (!renderedExpanded) {
      setIsExiting(false);
      return undefined;
    }

    if (prefersReducedMotion()) {
      setIsExiting(false);
      setRenderedExpanded(false);
      return undefined;
    }

    setIsExiting(true);
    const timerId = window.setTimeout(() => {
      setRenderedExpanded(false);
      setIsExiting(false);
    }, LIMITS.SESSION_EXIT_MS);

    return () => window.clearTimeout(timerId);
  }, [isExpanded, renderedExpanded]);

  if (renderedExpanded) {
    return (
      <div
        className={`session-motion-wrap ${
          isExiting ? 'is-exiting' : 'is-entering'
        }`}
      >
        <SessionBundleView
          bundle={bundle}
          nowMs={nowMs}
          unlockState={unlockState}
          busyFileKey={busyFileKey}
          isDownloadingAll={isDownloadingAll}
          isRemoving={isRemoving}
          onUnlock={onUnlock}
          onOpenExtendModal={onOpenExtendModal}
          onRemoveSession={onRemoveSession}
          onFileAction={onFileAction}
          onDownloadAll={onDownloadAll}
          onCollapse={canCollapse ? onCollapse : undefined}
        />
      </div>
    );
  }

  const patient = bundle.patient || {};
  const patientTitle =
    patient.full_name || bundle.session_name || UI_TEXT.PATIENT_LABEL;
  const isActive = bundle.status === SESSION_STATUS.ACTIVE;
  const isLocked = bundle.status === SESSION_STATUS.LOCKED_OTP_REQUIRED;
  const isExpired = bundle.status === SESSION_STATUS.EXPIRED;
  const expiringSoon = isActive && isExpiringSoon(bundle.expires_at, nowMs);
  const reportsCount =
    typeof bundle.reports_count === 'number'
      ? bundle.reports_count
      : Array.isArray(bundle.reports)
      ? bundle.reports.length
      : 0;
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
      type="button"
      className="card collapsed-session-card session-card-enter"
      aria-expanded="false"
      onClick={() => onExpand(bundle.grant_id)}
    >
      <div className="collapsed-session-left">
        <span className="collapsed-avatar" aria-hidden="true">
          {getPatientInitials(patientTitle)}
        </span>
        <div className="collapsed-session-main">
          <div className="collapsed-session-name-row">
            <span className="collapsed-session-name">{patientTitle}</span>
            <span className="pill pill-brand pill-count tabular">
              {UI_TEXT.REPORTS_COUNT(reportsCount)}
            </span>
          </div>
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
          <ChevronDown size={20} strokeWidth={2} className="chevron-icon" />
        </span>
      </div>
    </button>
  );
}
