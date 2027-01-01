import { useEffect, useState } from 'react';
import {
  AlertTriangle,
  Archive,
  CheckCircle2,
  Clock,
  Download,
  Eye,
  FileText,
  Filter,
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
  SESSION_STATUS,
  STATUS_LABELS,
  UI_TEXT,
} from '../constants.js';
import {
  formatBiomarkerValue,
  formatCountdown,
  formatDate,
  formatDateTime,
  formatFileSize,
  isAbnormalBiomarker,
  isExpiringSoon,
  normalizeBiomarkerStatus,
} from '../utils/formatters.js';
import { AccessCodeGate } from './AccessCodeGate.jsx';
import { BiomarkerRangeBar } from './BiomarkerRangeBar.jsx';

function getBiomarkerHeaderClass(status) {
  if (status === BIOMARKER_STATUS.NORMAL) return 'bm-card-header is-normal';
  if (
    status === BIOMARKER_STATUS.LOW ||
    status === BIOMARKER_STATUS.HIGH ||
    status === BIOMARKER_STATUS.CRITICAL
  ) {
    return 'bm-card-header is-alert';
  }
  return 'bm-card-header is-neutral';
}

function getExtensionPillClass(status, isHero) {
  if (isHero) return 'pill pill-hero';
  if (status === 'approved') return 'pill pill-success';
  if (status === 'declined') return 'pill pill-danger';
  return 'pill pill-brand';
}

function getSourceLabel(source) {
  const normalized = String(source || '').trim().toLowerCase();
  if (normalized === 'upload' || normalized === 'patient_upload') return UI_TEXT.SOURCE_UPLOAD;
  if (
    normalized === 'lab' ||
    normalized === 'lab_verified' ||
    normalized === 'lab_direct'
  ) {
    return UI_TEXT.SOURCE_LAB;
  }
  return source || UI_TEXT.NOT_AVAILABLE;
}

export function SessionBundleView({
  bundle,
  nowMs,
  unlockState,
  busyFileKey,
  isRemoving,
  onUnlock,
  onOpenExtendModal,
  onRemoveSession,
  onFileAction,
}) {
  const [abnormalOnly, setAbnormalOnly] = useState(false);
  const [confirmingRemove, setConfirmingRemove] = useState(false);

  useEffect(() => {
    setAbnormalOnly(false);
    setConfirmingRemove(false);
  }, [bundle.grant_id]);

  const patient = bundle.patient || {};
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
    !isRevoked && (Boolean(bundle.can_request_extension) || isActive || isLocked || isExpired);

  const reports = Array.isArray(bundle.reports) ? bundle.reports : [];
  const totalAbnormal = reports.reduce(
    (sum, report) => sum + (typeof report.abnormal_count === 'number' ? report.abnormal_count : 0),
    0
  );

  const statusPillClass = isActive
    ? expiringSoon
      ? 'pill pill-hero-error'
      : 'pill pill-hero'
    : isLocked
    ? 'pill pill-brand'
    : isExpired
    ? 'pill pill-muted'
    : 'pill pill-danger';

  const StatusIcon = isActive
    ? expiringSoon
      ? Clock
      : CheckCircle2
    : isLocked
    ? Lock
    : isExpired
    ? Clock
    : ShieldOff;

  return (
    <div className="portal-content">
      <section className="card bundle-shell" aria-labelledby="bundle-session-title">
        <div className={isActive ? 'bundle-hero' : 'bundle-hero-inactive'}>
          <div className="bundle-header-top">
            <div className="bundle-title-group">
              <h1 id="bundle-session-title">
                {bundle.session_name || patient.full_name || UI_TEXT.PATIENT_LABEL}
              </h1>
              <div className="bundle-badges">
                <span className={statusPillClass}>
                  <StatusIcon size={12} strokeWidth={2} aria-hidden="true" />
                  <span>{STATUS_LABELS[status] || status}</span>
                </span>
                <span className={isActive ? 'pill pill-hero tabular' : 'pill pill-muted tabular'}>
                  {UI_TEXT.REPORTS_COUNT(bundle.reports_count ?? reports.length)}
                </span>
                {isActive && totalAbnormal > 0 && (
                  <span className="pill pill-hero-error tabular">
                    <AlertTriangle size={12} strokeWidth={2} aria-hidden="true" />
                    <span>{UI_TEXT.ABNORMAL_COUNT(totalAbnormal)}</span>
                  </span>
                )}
                {extensionStatus && (
                  <span className={getExtensionPillClass(extensionStatus, isActive)}>
                    <Clock size={12} strokeWidth={2} aria-hidden="true" />
                    <span>
                      {EXTENSION_STATUS_LABELS[extensionStatus] || extensionStatus}
                    </span>
                  </span>
                )}
              </div>
            </div>

            {(isActive || isLocked) && (
              <dl className="hero-meta-row">
                {bundle.expires_at && (
                  <div className="meta-item">
                    <dt className="meta-label">{UI_TEXT.EXPIRES_LABEL}</dt>
                    <dd className="meta-value tabular">{formatDateTime(bundle.expires_at)}</dd>
                  </div>
                )}
                {isActive && bundle.unlocked_until && (
                  <div className="meta-item">
                    <dt className="meta-label">{UI_TEXT.UNLOCK_WINDOW_LABEL}</dt>
                    <dd className="meta-value tabular">
                      {formatCountdown(bundle.unlocked_until, nowMs)}
                    </dd>
                  </div>
                )}
              </dl>
            )}
          </div>

          <dl className="patient-strip">
            <div className="meta-item">
              <dt className="meta-label">{UI_TEXT.PATIENT_LABEL}</dt>
              <dd className="meta-value">{patient.full_name || UI_TEXT.NOT_AVAILABLE}</dd>
            </div>
            <div className="meta-item">
              <dt className="meta-label">{UI_TEXT.GENDER_LABEL}</dt>
              <dd className="meta-value">{patient.gender || UI_TEXT.NOT_AVAILABLE}</dd>
            </div>
            <div className="meta-item">
              <dt className="meta-label">{UI_TEXT.AGE_LABEL}</dt>
              <dd className="meta-value tabular">
                {patient.age_bracket || UI_TEXT.NOT_AVAILABLE}
              </dd>
            </div>
            <div className="meta-item">
              <dt className="meta-label">{UI_TEXT.BLOOD_TYPE_LABEL}</dt>
              <dd className="meta-value tabular">
                {patient.blood_type || UI_TEXT.NOT_AVAILABLE}
              </dd>
            </div>
          </dl>
        </div>

        <div className="bundle-toolbar-zone">
          <div className="toolbar-actions">
            {isActive && (
              <button
                type="button"
                className="filter-chip"
                aria-pressed={abnormalOnly}
                onClick={() => setAbnormalOnly((prev) => !prev)}
              >
                <Filter size={14} strokeWidth={1.75} aria-hidden="true" />
                <span>{UI_TEXT.ABNORMAL_ONLY}</span>
              </button>
            )}
          </div>

          <div className="toolbar-actions">
            {canExtend && (
              <button
                type="button"
                className="btn btn-secondary"
                onClick={onOpenExtendModal}
              >
                <Clock size={16} strokeWidth={1.75} aria-hidden="true" />
                <span>{UI_TEXT.REQUEST_MORE_TIME}</span>
              </button>
            )}

            {confirmingRemove ? (
              <>
                <button
                  type="button"
                  className="btn btn-secondary"
                  onClick={() => setConfirmingRemove(false)}
                  disabled={isRemoving}
                >
                  {UI_TEXT.CANCEL}
                </button>
                <button
                  type="button"
                  className="btn btn-danger-solid"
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
                className="btn btn-danger-outline"
                onClick={() => setConfirmingRemove(true)}
                disabled={isRemoving}
              >
                <Trash2 size={16} strokeWidth={1.75} aria-hidden="true" />
                <span>{UI_TEXT.REMOVE_SESSION}</span>
              </button>
            )}
          </div>
        </div>
      </section>

      {isLocked && (
        <AccessCodeGate
          mode="inline"
          title={UI_TEXT.UNLOCK_REQUIRED_TITLE}
          sessionName={bundle.session_name}
          patientName={patient.full_name}
          errorMessage={unlockState?.errorMessage}
          remainingAttempts={unlockState?.remainingAttempts}
          isRateLimited={Boolean(unlockState?.rateLimited)}
          isSubmitting={Boolean(unlockState?.isSubmitting)}
          submitLabel={UI_TEXT.UNLOCK_BUTTON}
          onSubmit={(code) => onUnlock(bundle.grant_id, code)}
        />
      )}

      {isExpired && (
        <section className="card state-card-left" aria-labelledby="expired-card-title">
          <div className="state-card-header">
            <div className="gate-header">
              <div className="gate-icon" aria-hidden="true">
                <Clock size={20} strokeWidth={1.75} />
              </div>
              <h2 id="expired-card-title">{UI_TEXT.GRANT_EXPIRED}</h2>
            </div>
            <span className="pill pill-muted">
              <Clock size={12} strokeWidth={2} aria-hidden="true" />
              <span>{UI_TEXT.EXPIRED_BADGE}</span>
            </span>
          </div>
          <dl className="gate-meta">
            <div className="meta-item">
              <dt className="meta-label">{UI_TEXT.EXPIRES_LABEL}</dt>
              <dd className="meta-value tabular">{formatDateTime(bundle.expires_at)}</dd>
            </div>
            <div className="meta-item">
              <dt className="meta-label">{UI_TEXT.REPORTS_LABEL}</dt>
              <dd className="meta-value tabular">{bundle.reports_count ?? 0}</dd>
            </div>
          </dl>
          {canExtend && (
            <div className="toolbar-actions">
              <button
                type="button"
                className="btn btn-primary"
                onClick={onOpenExtendModal}
              >
                <Clock size={16} strokeWidth={1.75} aria-hidden="true" />
                <span>{UI_TEXT.REQUEST_MORE_TIME}</span>
              </button>
            </div>
          )}
        </section>
      )}

      {isRevoked && (
        <section className="card state-card-left" aria-labelledby="revoked-card-title">
          <div className="state-card-header">
            <div className="gate-header">
              <div className="gate-icon gate-icon-danger" aria-hidden="true">
                <ShieldOff size={20} strokeWidth={1.75} />
              </div>
              <h2 id="revoked-card-title">
                {status === SESSION_STATUS.REMOVED_BY_DOCTOR
                  ? UI_TEXT.GRANT_REMOVED_DOCTOR
                  : UI_TEXT.GRANT_REVOKED_PATIENT}
              </h2>
            </div>
            <span className="pill pill-danger">
              <ShieldOff size={12} strokeWidth={2} aria-hidden="true" />
              <span>{STATUS_LABELS[status] || UI_TEXT.REVOKED_BADGE}</span>
            </span>
          </div>
          {bundle.revoked_at && (
            <dl className="gate-meta">
              <div className="meta-item">
                <dt className="meta-label">{UI_TEXT.REMOVED_ON_LABEL}</dt>
                <dd className="meta-value tabular">{formatDateTime(bundle.revoked_at)}</dd>
              </div>
              <div className="meta-item">
                <dt className="meta-label">{UI_TEXT.REPORTS_LABEL}</dt>
                <dd className="meta-value tabular">{bundle.reports_count ?? 0}</dd>
              </div>
            </dl>
          )}
        </section>
      )}

      {isActive && reports.length === 0 && (
        <section className="card state-card">
          <div className="state-icon" aria-hidden="true">
            <FileText size={28} strokeWidth={1.75} />
          </div>
          <p>{UI_TEXT.NO_REPORTS}</p>
        </section>
      )}

      {isActive &&
        reports.map((report) => {
          const allBiomarkers = Array.isArray(report.biomarkers) ? report.biomarkers : [];
          const visibleBiomarkers = abnormalOnly
            ? allBiomarkers.filter(isAbnormalBiomarker)
            : allBiomarkers;
          const fileInfo = report.original_file || {};
          const fileArchived = Boolean(fileInfo.archived_after_retention);
          const fileAvailable = Boolean(fileInfo.available) && !fileArchived;
          const inlineKey = `${bundle.grant_id}:${report.id}:${FILE_DISPOSITION.INLINE}`;
          const downloadKey = `${bundle.grant_id}:${report.id}:${FILE_DISPOSITION.ATTACHMENT}`;
          const isViewing = busyFileKey === inlineKey;
          const isDownloading = busyFileKey === downloadKey;

          return (
            <div key={report.id} className="report-group">
              <article className="card report-card">
                <div className="report-header">
                  <h2>{report.title || UI_TEXT.REPORTS_LABEL}</h2>
                  {typeof report.abnormal_count === 'number' && report.abnormal_count > 0 ? (
                    <span className="pill pill-danger tabular">
                      <AlertTriangle size={12} strokeWidth={2} aria-hidden="true" />
                      <span>{UI_TEXT.ABNORMAL_COUNT(report.abnormal_count)}</span>
                    </span>
                  ) : (
                    <span className="pill pill-success">
                      <CheckCircle2 size={12} strokeWidth={2} aria-hidden="true" />
                      <span>{BIOMARKER_STATUS_LABELS[BIOMARKER_STATUS.NORMAL]}</span>
                    </span>
                  )}
                </div>

                {(report.laboratory_name || report.test_date || report.source) && (
                  <dl className="report-meta-strip">
                    {report.laboratory_name && (
                      <div className="meta-item">
                        <dt className="meta-label">{UI_TEXT.LAB_LABEL}</dt>
                        <dd className="meta-value">{report.laboratory_name}</dd>
                      </div>
                    )}
                    {report.test_date && (
                      <div className="meta-item">
                        <dt className="meta-label">{UI_TEXT.DATE_LABEL}</dt>
                        <dd className="meta-value tabular">{formatDate(report.test_date)}</dd>
                      </div>
                    )}
                    {report.source && (
                      <div className="meta-item">
                        <dt className="meta-label">{UI_TEXT.SOURCE_LABEL}</dt>
                        <dd className="meta-value">{getSourceLabel(report.source)}</dd>
                      </div>
                    )}
                  </dl>
                )}

                <div className="doc-row">
                  <div className="doc-info">
                    <div className="doc-icon" aria-hidden="true">
                      {fileArchived ? (
                        <Archive size={18} strokeWidth={1.75} />
                      ) : (
                        <FileText size={18} strokeWidth={1.75} />
                      )}
                    </div>
                    <div className="doc-text">
                      <span className="doc-name">
                        {fileInfo.file_name || UI_TEXT.ORIGINAL_DOCUMENT}
                      </span>
                      <div className="doc-meta">
                        <span>{UI_TEXT.ORIGINAL_DOCUMENT}</span>
                        {typeof fileInfo.size_bytes === 'number' && (
                          <span>{formatFileSize(fileInfo.size_bytes)}</span>
                        )}
                      </div>
                    </div>
                  </div>

                  <div className="doc-actions">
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
                          disabled={isViewing || isDownloading}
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
                          disabled={isViewing || isDownloading}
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
                </div>
              </article>

              <section className="biomarker-section" aria-label={UI_TEXT.EXTRACTED_BIOMARKERS}>
                <div className="section-header">
                  <h3>{UI_TEXT.EXTRACTED_BIOMARKERS}</h3>
                  <span className="pill pill-muted tabular">{visibleBiomarkers.length}</span>
                </div>

                {visibleBiomarkers.length === 0 ? (
                  <div className="card state-card">
                    <p>
                      {abnormalOnly ? UI_TEXT.NO_ABNORMAL_BIOMARKERS : UI_TEXT.NO_BIOMARKERS}
                    </p>
                  </div>
                ) : (
                  <div className="biomarker-grid">
                    {visibleBiomarkers.map((biomarker, index) => {
                      const bmStatus = normalizeBiomarkerStatus(biomarker.status);
                      const isAlert =
                        bmStatus === BIOMARKER_STATUS.LOW ||
                        bmStatus === BIOMARKER_STATUS.HIGH ||
                        bmStatus === BIOMARKER_STATUS.CRITICAL;
                      const cardKey = `${report.id}-${biomarker.name || biomarker.raw_name || index}-${index}`;
                      const statusLabel =
                        BIOMARKER_STATUS_LABELS[bmStatus] || BIOMARKER_STATUS_LABELS.unknown;

                      return (
                        <article key={cardKey} className="biomarker-card">
                          <div className={getBiomarkerHeaderClass(bmStatus)}>
                            <div className="bm-card-title-wrap">
                              <span className="bm-card-name">
                                {biomarker.name || biomarker.raw_name || UI_TEXT.NOT_AVAILABLE}
                              </span>
                              {biomarker.raw_name && biomarker.raw_name !== biomarker.name && (
                                <span className="bm-card-raw">{biomarker.raw_name}</span>
                              )}
                            </div>
                            <span className="bm-card-status">{statusLabel}</span>
                          </div>

                          <div className="bm-card-body">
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
                )}
              </section>
            </div>
          );
        })}
    </div>
  );
}
