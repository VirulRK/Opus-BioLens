import {
  CheckCircle2,
  Clock,
  Lock,
  Plus,
  ShieldOff,
  Trash2,
  Users,
} from 'lucide-react';
import {
  SESSION_STATUS,
  STATUS_LABELS,
  TABS,
  UI_TEXT,
} from '../constants.js';
import { formatCountdown, isExpiringSoon } from '../utils/formatters.js';

function getStatusPillProps(bundle, nowMs) {
  const status = bundle.status;
  if (status === SESSION_STATUS.ACTIVE) {
    if (isExpiringSoon(bundle.expires_at, nowMs)) {
      return {
        className: 'pill pill-warning',
        label: STATUS_LABELS[status],
        Icon: Clock,
      };
    }
    return {
      className: 'pill pill-success',
      label: STATUS_LABELS[status],
      Icon: CheckCircle2,
    };
  }
  if (status === SESSION_STATUS.LOCKED_OTP_REQUIRED) {
    return {
      className: 'pill pill-warning',
      label: STATUS_LABELS[status],
      Icon: Lock,
    };
  }
  if (status === SESSION_STATUS.EXPIRED) {
    return {
      className: 'pill pill-muted',
      label: STATUS_LABELS[status],
      Icon: Clock,
    };
  }
  return {
    className: 'pill pill-danger',
    label: STATUS_LABELS[status] || STATUS_LABELS[SESSION_STATUS.REVOKED],
    Icon: ShieldOff,
  };
}

export function BundleSidebar({
  bundles,
  deletedCount,
  activeTab,
  selectedGrantId,
  nowMs,
  onSelectTab,
  onSelectGrant,
  onOpenAddModal,
}) {
  return (
    <aside className="card sidebar-card" aria-label="Patient sessions">
      <div className="sidebar-tabs" role="tablist" aria-label="Session lists">
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === TABS.SESSIONS}
          className="tab-pill"
          onClick={() => onSelectTab(TABS.SESSIONS)}
        >
          <Users size={14} strokeWidth={1.75} aria-hidden="true" />
          <span>{UI_TEXT.SESSIONS_TAB}</span>
          <span className="tabular">{bundles.length}</span>
        </button>
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === TABS.DELETED}
          className="tab-pill"
          onClick={() => onSelectTab(TABS.DELETED)}
        >
          <Trash2 size={14} strokeWidth={1.75} aria-hidden="true" />
          <span>{UI_TEXT.DELETED_TAB}</span>
          <span className="tabular">{deletedCount}</span>
        </button>
      </div>

      {activeTab === TABS.SESSIONS && (
        <>
          {bundles.length === 0 ? (
            <p className="sidebar-empty">{UI_TEXT.NO_SESSIONS_TITLE}</p>
          ) : (
            <ul className="sidebar-list sidebar-list-scroll">
              {bundles.map((bundle) => {
                const isSelected = bundle.grant_id === selectedGrantId;
                const { className, label, Icon } = getStatusPillProps(bundle, nowMs);
                const patientName = bundle.patient?.full_name || UI_TEXT.PATIENT_LABEL;
                const showCountdown =
                  bundle.status === SESSION_STATUS.ACTIVE ||
                  bundle.status === SESSION_STATUS.LOCKED_OTP_REQUIRED;

                return (
                  <li key={bundle.grant_id}>
                    <button
                      type="button"
                      className={`sidebar-item ${isSelected ? 'is-selected' : ''}`}
                      aria-current={isSelected ? 'true' : undefined}
                      onClick={() => onSelectGrant(bundle.grant_id)}
                    >
                      <div className="sidebar-item-top">
                        <span className="sidebar-patient-name">{patientName}</span>
                        <span className={className}>
                          <Icon size={12} strokeWidth={2} aria-hidden="true" />
                          <span>{label}</span>
                        </span>
                      </div>
                      <div className="sidebar-session-meta">
                        <span className="sidebar-session-name">
                          {bundle.session_name || UI_TEXT.REPORTS_COUNT(bundle.reports_count || 0)}
                        </span>
                        {showCountdown && (
                          <span className="tabular">
                            {formatCountdown(bundle.expires_at, nowMs)}
                          </span>
                        )}
                      </div>
                    </button>
                  </li>
                );
              })}
            </ul>
          )}
        </>
      )}

      <button type="button" className="btn btn-soft" onClick={onOpenAddModal}>
        <Plus size={16} strokeWidth={2} aria-hidden="true" />
        <span>{UI_TEXT.ADD_SESSION}</span>
      </button>
    </aside>
  );
}
