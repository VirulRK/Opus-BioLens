import { useEffect, useId, useRef, useState } from 'react';
import { AlertCircle, Link2, Loader2, X } from 'lucide-react';
import { LIMITS, UI_TEXT } from '../constants.js';
import {
  extractTokenFromInput,
  formatAccessCode,
  normalizeAccessCode,
} from '../utils/formatters.js';
import { QrScannerSection } from './QrScannerSection.jsx';

function getFocusableElements(container) {
  if (!container) return [];
  return Array.from(
    container.querySelectorAll(
      'button:not([disabled]), [href], input:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])'
    )
  );
}

export function AddSessionModal({
  isOpen,
  isSubmitting = false,
  errorState = null,
  onClose,
  onSubmit,
}) {
  const [linkValue, setLinkValue] = useState('');
  const [codeValue, setCodeValue] = useState('');
  const panelRef = useRef(null);
  const linkInputRef = useRef(null);
  const codeInputRef = useRef(null);
  const onCloseRef = useRef(onClose);
  const linkId = useId();
  const codeId = useId();

  useEffect(() => {
    onCloseRef.current = onClose;
  }, [onClose]);

  useEffect(() => {
    if (!isOpen) return undefined;
    setLinkValue('');
    setCodeValue('');
    const previousFocus = document.activeElement;
    linkInputRef.current?.focus();

    const handleQrScan = (decodedValue) => {
    const scannedToken = extractTokenFromInput(decodedValue);
    if (!scannedToken) return false;
    setLinkValue(decodedValue);
    onSubmit({
      token: scannedToken,
      accessCode: normalizedCode || null,
    });
    return true;
  };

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
    const handleQrScan = (decodedValue) => {
    const scannedToken = extractTokenFromInput(decodedValue);
    if (!scannedToken) return false;
    setLinkValue(decodedValue);
    onSubmit({
      token: scannedToken,
      accessCode: normalizedCode || null,
    });
    return true;
  };

  return () => window.removeEventListener('keydown', handleKeyDown);
  }, [isOpen]);

  useEffect(() => {
    if (errorState?.requireCode) {
      codeInputRef.current?.focus();
    }
  }, [errorState]);

  if (!isOpen) return null;

  const token = extractTokenFromInput(linkValue);
  const normalizedCode = normalizeAccessCode(codeValue);
  const canSubmit =
    token.length > 0 &&
    !isSubmitting &&
    (!errorState?.requireCode || normalizedCode.length === LIMITS.ACCESS_CODE_LENGTH);

  const handleSubmit = (event) => {
    event.preventDefault();
    if (!canSubmit) return;
    onSubmit({
      token,
      accessCode: normalizedCode || null,
    });
  };

  const handleQrScan = (decodedValue) => {
    const scannedToken = extractTokenFromInput(decodedValue);
    if (!scannedToken) return false;
    setLinkValue(decodedValue);
    onSubmit({
      token: scannedToken,
      accessCode: normalizedCode || null,
    });
    return true;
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
        aria-labelledby="add-session-title"
      >
        <div className="modal-header">
          <h2 id="add-session-title">{UI_TEXT.ADD_MODAL_TITLE}</h2>
          <button
            type="button"
            className="btn btn-secondary btn-icon"
            onClick={onClose}
            disabled={isSubmitting}
            aria-label={UI_TEXT.CLOSE}
          >
            <X size={18} strokeWidth={1.75} aria-hidden="true" />
          </button>
        </div>

        {(errorState?.patientName || errorState?.sessionName) && (
          <dl className="gate-meta">
            {errorState.patientName && (
              <div className="meta-item">
                <dt className="meta-label">{UI_TEXT.PATIENT_LABEL}</dt>
                <dd className="meta-value">{errorState.patientName}</dd>
              </div>
            )}
            {errorState.sessionName && (
              <div className="meta-item">
                <dt className="meta-label">{UI_TEXT.SESSION_LABEL}</dt>
                <dd className="meta-value">{errorState.sessionName}</dd>
              </div>
            )}
          </dl>
        )}

        {errorState?.message && (
          <div
            className={`alert-banner ${
              errorState.requireCode ? 'alert-neutral' : 'alert-danger'
            }`}
            role="alert"
          >
            <AlertCircle size={18} strokeWidth={1.75} aria-hidden="true" />
            <span className="tabular">
              {errorState.message}
              {typeof errorState.remainingAttempts === 'number' && !errorState.rateLimited
                ? ` (${UI_TEXT.ATTEMPTS_REMAINING(errorState.remainingAttempts)})`
                : ''}
            </span>
          </div>
        )}

        <QrScannerSection
          isModalOpen={isOpen}
          disabled={isSubmitting}
          onScan={handleQrScan}
        />

        <div className="modal-divider" aria-hidden="true">
          <span>{UI_TEXT.OR_DIVIDER}</span>
        </div>

        <form className="gate-form" onSubmit={handleSubmit} noValidate>
          <div className="field-group">
            <label className="field-label" htmlFor={linkId}>
              {UI_TEXT.SHARE_LINK_LABEL}
            </label>
            <input
              ref={linkInputRef}
              id={linkId}
              name="share_link"
              type="text"
              autoComplete="off"
              spellCheck={false}
              placeholder={UI_TEXT.SHARE_LINK_PLACEHOLDER}
              value={linkValue}
              onChange={(event) => setLinkValue(event.target.value)}
              disabled={isSubmitting}
              className="field-input"
            />
          </div>

          <div className="field-group">
            <label className="field-label" htmlFor={codeId}>
              {errorState?.requireCode
                ? UI_TEXT.ACCESS_CODE_LABEL
                : UI_TEXT.OPTIONAL_CODE_LABEL}
            </label>
            <input
              ref={codeInputRef}
              id={codeId}
              name="access_code"
              type="text"
              autoComplete="one-time-code"
              autoCapitalize="characters"
              spellCheck={false}
              placeholder={UI_TEXT.ACCESS_CODE_PLACEHOLDER}
              value={codeValue}
              onChange={(event) => setCodeValue(formatAccessCode(event.target.value))}
              disabled={isSubmitting || errorState?.rateLimited}
              className="field-input field-input-code"
            />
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
            <button type="submit" className="btn btn-primary" disabled={!canSubmit}>
              {isSubmitting ? (
                <Loader2 size={16} strokeWidth={2} className="spinner" aria-hidden="true" />
              ) : (
                <Link2 size={16} strokeWidth={1.75} aria-hidden="true" />
              )}
              <span>{UI_TEXT.ADD_BUTTON}</span>
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
