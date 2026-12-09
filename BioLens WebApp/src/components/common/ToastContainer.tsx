import React from 'react';
import { CheckCircle2, X } from 'lucide-react';
import { useBioLens } from '../../context/BioLensContext';

export const ToastContainer: React.FC = () => {
  const { toasts, dismissToast } = useBioLens();

  if (toasts.length === 0) return null;

  return (
    <div id="toast-root" aria-live="polite">
      {toasts.map((t) => {
        const iconColor =
          t.variant === 'forest'
            ? '#fff'
            : t.variant === 'warning'
            ? '#D97706'
            : t.variant === 'danger'
            ? '#DC2626'
            : '#1B5E20';
        return (
          <div key={t.id} className={`toast-banner ${t.variant}`}>
            <div
              style={{
                width: 28,
                height: 28,
                borderRadius: '50%',
                background: t.variant === 'forest' ? 'rgba(255,255,255,0.2)' : 'var(--bl-mint)',
                color: iconColor,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                flexShrink: 0,
              }}
            >
              <CheckCircle2 size={17} />
            </div>
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ fontSize: 13.5, fontWeight: 800, lineHeight: 1.25 }}>{t.title}</div>
              {t.message && (
                <div style={{ fontSize: 12.5, opacity: 0.9, marginTop: 2, lineHeight: 1.35 }}>
                  {t.message}
                </div>
              )}
            </div>
            <button
              type="button"
              aria-label="Dismiss"
              onClick={() => dismissToast(t.id)}
              style={{ color: 'inherit', opacity: 0.75, padding: 2 }}
            >
              <X size={16} />
            </button>
          </div>
        );
      })}
    </div>
  );
};
