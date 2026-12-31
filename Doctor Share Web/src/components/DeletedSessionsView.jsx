import { useState } from 'react';
import { Lock, Trash2 } from 'lucide-react';
import { UI_TEXT } from '../constants.js';
import { formatDateTime } from '../utils/formatters.js';

export function DeletedSessionsView({ items, onClear }) {
  const [confirmingClear, setConfirmingClear] = useState(false);

  const handleConfirmClear = () => {
    onClear();
    setConfirmingClear(false);
  };

  return (
    <section className="card portal-content" aria-labelledby="deleted-sessions-heading">
      <div className="section-header">
        <h1 id="deleted-sessions-heading">{UI_TEXT.DELETED_TAB}</h1>
        {items.length > 0 && (
          <div className="toolbar-actions">
            {confirmingClear ? (
              <>
                <button
                  type="button"
                  className="btn btn-secondary"
                  onClick={() => setConfirmingClear(false)}
                >
                  {UI_TEXT.CANCEL}
                </button>
                <button
                  type="button"
                  className="btn btn-danger-solid"
                  onClick={handleConfirmClear}
                >
                  <Trash2 size={16} strokeWidth={1.75} aria-hidden="true" />
                  <span>{UI_TEXT.CONFIRM_CLEAR}</span>
                </button>
              </>
            ) : (
              <button
                type="button"
                className="btn btn-danger-outline"
                onClick={() => setConfirmingClear(true)}
              >
                <Trash2 size={16} strokeWidth={1.75} aria-hidden="true" />
                <span>{UI_TEXT.CLEAR_DELETED}</span>
              </button>
            )}
          </div>
        )}
      </div>

      {items.length === 0 ? (
        <div className="empty-well">
          <Lock size={28} strokeWidth={1.5} color="var(--bl-text-muted)" aria-hidden="true" />
          <p>{UI_TEXT.DELETED_EMPTY}</p>
        </div>
      ) : (
        <ul className="deleted-list">
          {items.map((item) => (
            <li key={item.grantId} className="deleted-row">
              <div className="deleted-info">
                <div className="gate-icon" aria-hidden="true">
                  <Lock size={18} strokeWidth={1.75} />
                </div>
                <div className="meta-item">
                  <span className="meta-value">{item.patientName || UI_TEXT.PATIENT_LABEL}</span>
                  <span className="meta-label">
                    {item.sessionName || UI_TEXT.NOT_AVAILABLE}
                  </span>
                </div>
              </div>
              <div className="deleted-meta">
                <span>{UI_TEXT.REPORTS_COUNT(item.reportsCount || 0)}</span>
                <span>
                  {UI_TEXT.REMOVED_ON_LABEL}: {formatDateTime(item.removedAt)}
                </span>
                <span className="pill pill-muted">
                  <Lock size={12} strokeWidth={2} aria-hidden="true" />
                  <span>{UI_TEXT.REVOKED_BADGE}</span>
                </span>
              </div>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}
