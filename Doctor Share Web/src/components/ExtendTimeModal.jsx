import { useEffect, useId, useRef, useState } from 'react';
import { Clock, Loader2, X } from 'lucide-react';
import { EXTENSION_PRESETS, LIMITS, UI_TEXT } from '../constants.js';

function getFocusableElements(container) {
  if (!container) return [];
  return Array.from(
    container.querySelectorAll(
      'button:not([disabled]), [href], input:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])'
    )
  );
}

export function ExtendTimeModal({
  isOpen,
  patientName,
  isSubmitting = false,
  onClose,
  onSubmit,
}) {
  const [selectedPresetId, setSelectedPresetId] = useState(EXTENSION_PRESETS[1].id);
  const [note, setNote] = useState('');
  const panelRef = useRef(null);
  const closeBtnRef = useRef(null);
  const onCloseRef = useRef(onClose);
  const noteId = useId();

  useEffect(() => {
    onCloseRef.current = onClose;
  }, [onClose]);

  useEffect(() => {
    if (!isOpen) return undefined;
    setSelectedPresetId(EXTENSION_PRESETS[1].id);
    setNote('');
    const previousFocus = document.activeElement;
    closeBtnRef.current?.focus();

    return () => {
      if (previousFocus instanceof HTMLElement) {
        previousFocus.focus();
      }
    };
  }, [isOpen]);

  useEffect(() => {
    if (!isOpen) return undefined;

    const handleKeyDown = (event) => {
      if (event.key === 'Escape') {
        event.preventDefault();
        onCloseRef.current();
        return;
      }
      if (event.key === 'Tab') {
        const focusable = getFocusableElements(panelRef.current);
        if (focusable.length === 0) return;
        const first = focusable[0];
        const last = focusable[focusable.length - 1];
        if (event.shiftKey && document.activeElement === first) {
          event.preventDefault();
          last.focus();
        } else if (!event.shiftKey && document.activeElement === last) {
          event.preventDefault();
          first.focus();
        }
      }
    };

    window.addEventListener('keydown', handleKeyDown);
    return () => window.removeEventListener('keydown', handleKeyDown);
  }, [isOpen]);

  if (!isOpen) return null;

  const selectedPreset =
    EXTENSION_PRESETS.find((preset) => preset.id === selectedPresetId) ||
    EXTENSION_PRESETS[1];

  const handleSubmit = (event) => {
    event.preventDefault();
    if (isSubmitting) return;
    onSubmit({
      durationValue: selectedPreset.durationValue,
      durationUnit: selectedPreset.durationUnit,
      note: note.trim(),
    });
  };

  return (
    <div
      className="modal-backdrop"
      role="presentation"
      onClick={(event) => {
        if (event.target === event.currentTarget && !isSubmitting) onClose();
      }}
    >
      <div
        ref={panelRef}
        className="modal-panel"
        role="dialog"
        aria-modal="true"
        aria-labelledby="extend-modal-title"
      >
        <div className="modal-header">
          <h2 id="extend-modal-title">{UI_TEXT.EXTEND_MODAL_TITLE}</h2>
          <button
            ref={closeBtnRef}
            type="button"
            className="btn btn-secondary btn-icon"
            onClick={onClose}
            disabled={isSubmitting}
            aria-label={UI_TEXT.CLOSE}
          >
            <X size={18} strokeWidth={1.75} aria-hidden="true" />
          </button>
        </div>

        {patientName && (
          <dl className="gate-meta">
            <div className="meta-item">
              <dt className="meta-label">{UI_TEXT.PATIENT_LABEL}</dt>
              <dd className="meta-value">{patientName}</dd>
            </div>
            <div className="meta-item">
              <dt className="meta-label">{UI_TEXT.DURATION_LABEL}</dt>
              <dd className="meta-value tabular">{selectedPreset.label}</dd>
            </div>
          </dl>
        )}

        <form className="gate-form" onSubmit={handleSubmit}>
          <div className="field-group">
            <span className="field-label">{UI_TEXT.DURATION_LABEL}</span>
            <div className="preset-grid" role="group" aria-label={UI_TEXT.DURATION_LABEL}>
              {EXTENSION_PRESETS.map((preset) => (
                <button
                  key={preset.id}
                  type="button"
                  className="preset-btn"
                  aria-pressed={selectedPresetId === preset.id}
                  onClick={() => setSelectedPresetId(preset.id)}
                  disabled={isSubmitting}
                >
                  {preset.label}
                </button>
              ))}
            </div>
          </div>

          <div className="field-group">
            <label className="field-label" htmlFor={noteId}>
              {UI_TEXT.NOTE_LABEL}
            </label>
            <textarea
              id={noteId}
              className="field-textarea"
              maxLength={LIMITS.EXTENSION_NOTE_MAX}
              placeholder={UI_TEXT.NOTE_PLACEHOLDER}
              value={note}
              onChange={(event) => setNote(event.target.value)}
              disabled={isSubmitting}
            />
            <div className="field-footer">
              <span>
                {note.length}/{LIMITS.EXTENSION_NOTE_MAX}
              </span>
            </div>
          </div>

          <div className="modal-actions">
            <button
              type="button"
              className="btn btn-secondary"
              onClick={onClose}
              disabled={isSubmitting}
            >
              {UI_TEXT.CANCEL}
            </button>
            <button type="submit" className="btn btn-primary" disabled={isSubmitting}>
              {isSubmitting ? (
                <Loader2 size={16} strokeWidth={2} className="spinner" aria-hidden="true" />
              ) : (
                <Clock size={16} strokeWidth={1.75} aria-hidden="true" />
              )}
              <span>{UI_TEXT.SEND_REQUEST}</span>
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
