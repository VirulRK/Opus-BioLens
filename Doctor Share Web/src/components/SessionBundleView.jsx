import { useEffect, useId, useState } from 'react';
import {
  AlertCircle,
  Archive,
  ChevronUp,
  Clock,
  Download,
  Eye,
  FileText,
  KeyRound,
  Loader2,
  Lock,
  ShieldOff,
  Trash2,
} from 'lucide-react';
import {
  BIOMARKER_STATUS,
  BIOMARKER_STATUS_LABELS,
  EXTENSION_STATUS_LABELS,
  FILE_DISPOSITION,
  LIMITS,
  SESSION_STATUS,
  STATUS_LABELS,
  UI_TEXT,
} from '../constants.js';
import {
  formatAccessCode,
  formatBiomarkerValue,
  formatCountdown,
  formatDateTime,
  isExpiringSoon,
  normalizeAccessCode,
  normalizeBiomarkerStatus,
} from '../utils/formatters.js';
import { BiomarkerRangeBar } from './BiomarkerRangeBar.jsx';

function getBiomarkerHeaderClass(status) {
  if (status === BIOMARKER_STATUS.NORMAL) return 'bm-tile-header is-normal';
  if (
    status === BIOMARKER_STATUS.LOW ||
    status === BIOMARKER_STATUS.HIGH ||
    status === BIOMARKER_STATUS.CRITICAL
  ) {
    return 'bm-tile-header is-alert';
  }
  return 'bm-tile-header is-neutral';
}

function getExtensionPillClass(status, isHero = false) {
  if (isHero) return 'pill pill-hero-status';
  if (status === 'approved') return 'pill pill-success';
  if (status === 'declined') return 'pill pill-danger';
  return 'pill pill-brand';
}

export function SessionBundleView({
  bundle,
  nowMs,
  unlockState,
  busyFileKey,
  isDownloadingAll = false,
  isRemoving,
  onUnlock,
  onOpenExtendModal,
  onRemoveSession,
  onFileAction,
  onDownloadAll,
  onCollapse,
}) {
  const [confirmingRemove, setConfirmingRemove] = useState(false);
  const [codeValue, setCodeValue] = useState('');
  const unlockInputId = useId();
  const unlockErrorId = useId();

  useEffect(() => {
    setConfirmingRemove(false);
    setCodeValue('');
  }, [bundle.grant_id]);

  const patient = bundle.patient || {};
  const patientTitle = patient.full_name || bundle.session_name || UI_TEXT.PATIENT_LABEL;
  const status = bundle.status;
  const isActive = status === SESSION_STATUS.ACTIVE;
  const isLocked = status === SESSION_STATUS.LOCKED_OTP_REQUIRED;
  const isExpired = status === SESSION_STATUS.EXPIRED;
  const isRevoked =
    status === SESSION_STATUS.REVOKED ||
    status === SESSION_STATUS.REMOVED_BY_DOCTOR;

  const expiringSoon = isActive && isExpiringSoon(bundle.expires_at, nowMs);
  const extensionStatus = bundle.extension_request?.status;
  const canExtend =
    !isRevoked && (Boolean(bundle.can_request_extension) || isActive || isExpired);

  const patientFacts = [
    patient.gender,
    patient.age_bracket,
    patient.blood_type,
    patient.weight,
  ].filter(Boolean);

  const renderRemoveControls = (onHero = false) => {
    const cancelClass = onHero ? 'btn btn-hero-ghost' : 'btn btn-secondary';
    const removeClass = onHero ? 'btn btn-hero-ghost' : 'btn btn-danger-outline';
    const confirmClass = onHero
      ? 'btn btn-danger-solid btn-compact'
      : 'btn btn-danger-solid';

    return confirmingRemove ? (
      <>
        <button
          type="button"
          className={cancelClass}
          onClick={() => setConfirmingRemove(false)}
          disabled={isRemoving}
        >
          {UI_TEXT.CANCEL}
        </button>
        <button
          type="button"
          className={confirmClass}
          onClick={() => onRemoveSession(bundle)}
          disabled={isRemoving}
        >
          {isRemoving ? (
            <Loader2 size={16} strokeWidth={2} className="spinner" aria-hidden="true" />
          ) : (
            <Trash2 size={16} strokeWidth={1.75} aria-hidden="true" />
          )}
          <span>{UI_TEXT.CONFIRM_REMOVE}</span>
        </button>
      </>
    ) : (
      <button
        type="button"
        className={removeClass}
        onClick={() => setConfirmingRemove(true)}
        disabled={isRemoving}
      >
        <Trash2 size={14} strokeWidth={1.75} aria-hidden="true" />
        <span>{UI_TEXT.REMOVE_SESSION}</span>
      </button>
    );
  };

  if (isLocked) {
    const normalizedCode = normalizeAccessCode(codeValue);
    const isSubmitting = Boolean(unlockState?.isSubmitting);
    const isRateLimited = Boolean(unlockState?.rateLimited);
    const canUnlock =
      normalizedCode.length === LIMITS.ACCESS_CODE_LENGTH &&
      !isSubmitting &&
      !isRateLimited;

    const handleUnlockSubmit = (event) => {
      event.preventDefault();
      if (!canUnlock) return;
      onUnlock(bundle.grant_id, normalizedCode);
    };

    return (
      <section className="card minimal-session-card" aria-labelledby="locked-patient-title">
        <div className="minimal-session-header">
          <h1 id="locked-patient-title">{patientTitle}</h1>
          <div className="minimal-session-pills">
            <span className="pill pill-brand">
              <Lock size={12} strokeWidth={2} aria-hidden="true" />
              <span>{STATUS_LABELS[SESSION_STATUS.LOCKED_OTP_REQUIRED]}</span>
            </span>
            {onCollapse && (
              <button
                type="button"
                className="btn btn-quiet"
                onClick={onCollapse}
                aria-expanded="true"
                aria-label={UI_TEXT.COLLAPSE_LABEL}
              >
                <ChevronUp size={16} strokeWidth={1.75} aria-hidden="true" />
              </button>
            )}
          </div>
        </div>

        {unlockState?.errorMessage && (
          <div id={unlockErrorId} className="alert-banner alert-danger" role="alert">
            <AlertCircle size={18} strokeWidth={1.75} aria-hidden="true" />
            <span className="tabular">
              {unlockState.errorMessage}
              {typeof unlockState.remainingAttempts === 'number' && !isRateLimited
                ? ` (${UI_TEXT.ATTEMPTS_REMAINING(unlockState.remainingAttempts)})`
                : ''}
            </span>
          </div>
        )}

        <form className="gate-form" onSubmit={handleUnlockSubmit} noValidate>
          <div className="field-group">
            <label className="field-label" htmlFor={unlockInputId}>
              {UI_TEXT.ACCESS_CODE_LABEL}
            </label>
            <input
              id={unlockInputId}
              name="access_code"
              type="text"
              inputMode="text"
              autoComplete="one-time-code"
              autoCapitalize="characters"
              spellCheck={false}
              placeholder={UI_TEXT.ACCESS_CODE_PLACEHOLDER}
              value={codeValue}
              onChange={(event) => setCodeValue(formatAccessCode(event.target.value))}
              disabled={isRateLimited || isSubmitting}
              aria-invalid={Boolean(unlockState?.errorMessage)}
              aria-describedby={unlockState?.errorMessage ? unlockErrorId : undefined}
              className={`field-input field-input-code ${unlockState?.errorMessage ? 'is-error' : ''}`}
            />
          </div>

          <div className="minimal-session-actions">
            <button type="submit" className="btn btn-primary" disabled={!canUnlock}>
              {isSubmitting ? (
                <Loader2 size={16} strokeWidth={2} className="spinner" aria-hidden="true" />
              ) : (
                <KeyRound size={16} strokeWidth={1.75} aria-hidden="true" />
              )}
              <span>{UI_TEXT.UNLOCK_BUTTON}</span>
            </button>
            {renderRemoveControls(false)}
          </div>
        </form>
      </section>
    );
  }

  if (isExpired) {
    return (
      <section className="card minimal-session-card" aria-labelledby="expired-patient-title">
        <div className="minimal-session-header">
          <h1 id="expired-patient-title">{patientTitle}</h1>
          <div className="minimal-session-pills">
            {extensionStatus && (
              <span className={getExtensionPillClass(extensionStatus, false)}>
                <Clock size={12} strokeWidth={2} aria-hidden="true" />
                <span>
                  {EXTENSION_STATUS_LABELS[extensionStatus] || extensionStatus}
                </span>
              </span>
            )}
            <span className="pill pill-muted">
              <Clock size={12} strokeWidth={2} aria-hidden="true" />
              <span>{STATUS_LABELS[SESSION_STATUS.EXPIRED]}</span>
            </span>
            {onCollapse && (
              <button
                type="button"
                className="btn btn-quiet"
                onClick={onCollapse}
                aria-expanded="true"
                aria-label={UI_TEXT.COLLAPSE_LABEL}
              >
                <ChevronUp size={16} strokeWidth={1.75} aria-hidden="true" />
              </button>
            )}
          </div>
        </div>

        <div className="minimal-session-actions">
          {canExtend && (
            <button
              type="button"
              className="btn btn-primary"
              onClick={() => onOpenExtendModal(bundle.grant_id)}
            >
              <Clock size={16} strokeWidth={1.75} aria-hidden="true" />
              <span>{UI_TEXT.REQUEST_MORE_TIME}</span>
            </button>
          )}
          {renderRemoveControls(false)}
        </div>
      </section>
    );
  }

  if (isRevoked) {
    return (
      <section className="card minimal-session-card" aria-labelledby="revoked-patient-title">
        <div className="minimal-session-header">
          <h1 id="revoked-patient-title">{patientTitle}</h1>
          <div className="minimal-session-pills">
            <span className="pill pill-danger">
              <ShieldOff size={12} strokeWidth={2} aria-hidden="true" />
              <span>{STATUS_LABELS[status] || STATUS_LABELS[SESSION_STATUS.REVOKED]}</span>
            </span>
            {onCollapse && (
              <button
                type="button"
                className="btn btn-quiet"
                onClick={onCollapse}
                aria-expanded="true"
                aria-label={UI_TEXT.COLLAPSE_LABEL}
              >
                <ChevronUp size={16} strokeWidth={1.75} aria-hidden="true" />
              </button>
            )}
          </div>
        </div>

        <div className="minimal-session-actions">
          {renderRemoveControls(false)}
        </div>
      </section>
    );
  }

  const reports = Array.isArray(bundle.reports) ? bundle.reports : [];
  const availableFilesCount = reports.filter(
    (report) =>
      Boolean(report.original_file?.available) &&
      !Boolean(report.original_file?.archived_after_retention)
  ).length;
  const hasAnyBiomarkers = reports.some(
    (report) => Array.isArray(report.biomarkers) && report.biomarkers.length > 0
  );

  return (
    <div className="portal-content">
      <section className="card bundle-shell" aria-labelledby="bundle-patient-title">
        <div className="bundle-hero">
          <div className="bundle-header-top">
            <div className="bundle-title-group">
              <h1 id="bundle-patient-title">{patientTitle}</h1>
              {patientFacts.length > 0 && (
                <ul className="hero-patient-line" aria-label={UI_TEXT.PATIENT_LABEL}>
                  {patientFacts.map((fact, idx) => (
                    <li key={`${fact}-${idx}`} className="tabular">
                      {fact}
                    </li>
                  ))}
                </ul>
              )}
            </div>

            {bundle.expires_at && (
              <dl className="hero-expires">
                <div className="meta-item">
                  <dt className="meta-label">{UI_TEXT.EXPIRES_LABEL}</dt>
                  <dd className={`meta-value tabular ${expiringSoon ? 'is-expiring' : ''}`}>
                    {expiringSoon
                      ? formatCountdown(bundle.expires_at, nowMs)
                      : formatDateTime(bundle.expires_at)}
                  </dd>
                </div>
              </dl>
            )}
          </div>

          <div className="hero-actions-row">
            <div className="hero-status-slot">
              {extensionStatus && (
                <span className={getExtensionPillClass(extensionStatus, true)}>
                  <Clock size={12} strokeWidth={2} aria-hidden="true" />
                  <span>
                    {EXTENSION_STATUS_LABELS[extensionStatus] || extensionStatus}
                  </span>
                </span>
              )}
            </div>

            <div className="hero-action-buttons">
              {onCollapse && (
                <button
                  type="button"
                  className="btn btn-hero-ghost"
                  onClick={onCollapse}
                  aria-expanded="true"
                >
                  <ChevronUp size={14} strokeWidth={2} aria-hidden="true" />
                  <span>{UI_TEXT.COLLAPSE_LABEL}</span>
                </button>
              )}
              {canExtend && (
                <button
                  type="button"
                  className="btn btn-hero-ghost"
                  onClick={() => onOpenExtendModal(bundle.grant_id)}
                >
                  <Clock size={14} strokeWidth={1.75} aria-hidden="true" />
                  <span>{UI_TEXT.REQUEST_MORE_TIME}</span>
                </button>
              )}
              {renderRemoveControls(true)}
            </div>
          </div>
        </div>

        <div className="original-reports-panel">
          <div className="original-reports-header">
            <h2 className="section-heading">{UI_TEXT.ORIGINAL_REPORTS_HEADING}</h2>
            <button
              type="button"
              className="btn btn-quiet"
              onClick={() => onDownloadAll(bundle)}
              disabled={availableFilesCount === 0 || isDownloadingAll}
            >
              {isDownloadingAll ? (
                <Loader2 size={14} strokeWidth={2} className="spinner" aria-hidden="true" />
              ) : (
                <Download size={14} strokeWidth={1.75} aria-hidden="true" />
              )}
              <span>{UI_TEXT.DOWNLOAD_ALL}</span>
            </button>
          </div>

          {reports.length === 0 ? (
            <p className="panel-empty-text">{UI_TEXT.NO_REPORTS}</p>
          ) : (
            <ul className="original-reports-list">
              {reports.map((report) => {
                const fileInfo = report.original_file || {};
                const fileArchived = Boolean(fileInfo.archived_after_retention);
                const fileAvailable = Boolean(fileInfo.available) && !fileArchived;
                const inlineKey = `${bundle.grant_id}:${report.id}:${FILE_DISPOSITION.INLINE}`;
                const downloadKey = `${bundle.grant_id}:${report.id}:${FILE_DISPOSITION.ATTACHMENT}`;
                const isViewing = busyFileKey === inlineKey;
                const isDownloading = busyFileKey === downloadKey;

                return (
                  <li key={report.id} className="original-report-item">
                    <div className="original-report-meta">
                      <div className="original-report-icon" aria-hidden="true">
                        {fileArchived ? (
                          <Archive size={18} strokeWidth={1.75} />
                        ) : (
                          <FileText size={18} strokeWidth={1.75} />
                        )}
                      </div>
                      <span className="original-report-name">
                        {report.title || UI_TEXT.ORIGINAL_DOCUMENT}
                      </span>
                    </div>

                    <div className="original-report-actions">
                      {fileAvailable ? (
                        <>
                          <button
                            type="button"
                            className="btn btn-secondary"
                            onClick={() =>
                              onFileAction({
                                grantId: bundle.grant_id,
                                reportId: report.id,
                                fileName: fileInfo.file_name || report.title || 'report',
                                disposition: FILE_DISPOSITION.INLINE,
                              })
                            }
                            disabled={isViewing || isDownloading || isDownloadingAll}
                          >
                            {isViewing ? (
                              <Loader2 size={16} strokeWidth={2} className="spinner" aria-hidden="true" />
                            ) : (
                              <Eye size={16} strokeWidth={1.75} aria-hidden="true" />
                            )}
                            <span>{UI_TEXT.VIEW_ORIGINAL}</span>
                          </button>
                          <button
                            type="button"
                            className="btn btn-primary"
                            onClick={() =>
                              onFileAction({
                                grantId: bundle.grant_id,
                                reportId: report.id,
                                fileName: fileInfo.file_name || report.title || 'report',
                                disposition: FILE_DISPOSITION.ATTACHMENT,
                              })
                            }
                            disabled={isViewing || isDownloading || isDownloadingAll}
                          >
                            {isDownloading ? (
                              <Loader2 size={16} strokeWidth={2} className="spinner" aria-hidden="true" />
                            ) : (
                              <Download size={16} strokeWidth={1.75} aria-hidden="true" />
                            )}
                            <span>{UI_TEXT.DOWNLOAD}</span>
                          </button>
                        </>
                      ) : (
                        <span className="pill pill-muted">
                          <Archive size={12} strokeWidth={2} aria-hidden="true" />
                          <span>
                            {fileArchived ? UI_TEXT.ARCHIVED_90D : UI_TEXT.FILE_UNAVAILABLE}
                          </span>
                        </span>
                      )}
                    </div>
                  </li>
                );
              })}
            </ul>
          )}
        </div>
      </section>

      {reports.length > 0 && (
        <section className="card biomarkers-panel" aria-labelledby="biomarkers-heading">
          <h2 id="biomarkers-heading" className="section-heading">
            {UI_TEXT.BIOMARKERS_HEADING}
          </h2>

          {!hasAnyBiomarkers ? (
            <p className="panel-empty-text">{UI_TEXT.NO_BIOMARKERS}</p>
          ) : (
            <div className="biomarker-groups">
              {reports.map((report) => {
                const biomarkers = Array.isArray(report.biomarkers) ? report.biomarkers : [];
                if (biomarkers.length === 0) return null;

                return (
                  <div key={`bm-${report.id}`} className="biomarker-group">
                    {reports.length > 1 && (
                      <h3 className="biomarker-group-title">
                        {report.title || UI_TEXT.ORIGINAL_DOCUMENT}
                      </h3>
                    )}
                    <div className="biomarker-grid">
                      {biomarkers.map((biomarker, index) => {
                        const bmStatus = normalizeBiomarkerStatus(biomarker.status);
                        const isAlert =
                          bmStatus === BIOMARKER_STATUS.LOW ||
                          bmStatus === BIOMARKER_STATUS.HIGH ||
                          bmStatus === BIOMARKER_STATUS.CRITICAL;
                        const cardKey = `${report.id}-${biomarker.name || biomarker.raw_name || index}-${index}`;
                        const statusLabel =
                          BIOMARKER_STATUS_LABELS[bmStatus] || BIOMARKER_STATUS_LABELS.unknown;

                        return (
                          <article key={cardKey} className="bm-tile">
                            <div className={getBiomarkerHeaderClass(bmStatus)}>
                              <div className="bm-tile-title-wrap">
                                <span className="bm-tile-name">
                                  {biomarker.name || biomarker.raw_name || UI_TEXT.NOT_AVAILABLE}
                                </span>
                                {biomarker.raw_name && biomarker.raw_name !== biomarker.name && (
                                  <span className="bm-tile-raw">{biomarker.raw_name}</span>
                                )}
                              </div>
                              <span className="bm-tile-status">{statusLabel}</span>
                            </div>

                            <div className="bm-tile-body">
                              <div className="bm-metric-row">
                                <span className={`bm-metric-value ${isAlert ? 'is-alert' : ''}`}>
                                  {formatBiomarkerValue(biomarker)}
                                </span>
                                {biomarker.unit && (
                                  <span className="bm-metric-unit">{biomarker.unit}</span>
                                )}
                              </div>

                              <BiomarkerRangeBar biomarker={biomarker} />
                            </div>
                          </article>
                        );
                      })}
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </section>
      )}
    </div>
  );
}
