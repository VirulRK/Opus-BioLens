import { AlertCircle, CheckCircle2, Info, X } from 'lucide-react';
import { UI_TEXT } from '../constants.js';

export function Toast({ toast, onDismiss }) {
  if (!toast) return null;

  const variant = toast.variant || 'info';
  const Icon =
    variant === 'success'
      ? CheckCircle2
      : variant === 'error' || variant === 'warning'
      ? AlertCircle
      : Info;

  return (
    <div className="toast-container" role="status" aria-live="polite" aria-atomic="true">
      <div className={`toast-pill is-${variant}`}>
        <Icon size={16} strokeWidth={2} aria-hidden="true" />
        <span>{toast.message}</span>
        <button
          type="button"
          className="toast-close"
          onClick={onDismiss}
          aria-label={UI_TEXT.CLOSE}
        >
          <X size={14} strokeWidth={2} aria-hidden="true" />
        </button>
      </div>
    </div>
  );
}
