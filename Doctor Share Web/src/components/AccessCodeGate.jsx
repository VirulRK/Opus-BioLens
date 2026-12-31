import { useId, useState } from 'react';
import { AlertCircle, KeyRound, Loader2, Lock } from 'lucide-react';
import { LIMITS, UI_TEXT } from '../constants.js';
import { formatAccessCode, normalizeAccessCode } from '../utils/formatters.js';

export function AccessCodeGate({
  mode = 'standalone',
  title,
  sessionName,
  patientName,
  errorMessage,
  remainingAttempts,
  isRateLimited = false,
  isSubmitting = false,
  submitLabel,
  onSubmit,
  onCancel,
}) {
  const [codeValue, setCodeValue] = useState('');
  const inputId = useId();
  const errorId = useId();

  const normalized = normalizeAccessCode(codeValue);
  const canSubmit = normalized.length === LIMITS.ACCESS_CODE_LENGTH && !isSubmitting && !isRateLimited;

  const handleChange = (event) => {
    setCodeValue(formatAccessCode(event.target.value));
  };

  const handleSubmit = (event) => {
    event.preventDefault();
    if (!canSubmit) return;
    onSubmit(normalized);
  };

  const isInline = mode === 'inline';
  const headingText =
    title || (isInline ? UI_TEXT.UNLOCK_REQUIRED_TITLE : UI_TEXT.ACCESS_CODE_GATE_TITLE);
  const buttonText =
    submitLabel || (isInline ? UI_TEXT.UNLOCK_BUTTON : UI_TEXT.VERIFY_BUTTON);

  const card = (
    <div className={`gate-card ${isInline ? 'gate-card-inline' : ''}`}>
      <div className="gate-header">
        <div className={`gate-icon ${isInline ? 'gate-icon-warning' : ''}`} aria-hidden="true">
          {isInline ? <Lock size={20} strokeWidth={1.75} /> : <KeyRound size={20} strokeWidth={1.75} />}
        </div>
        {isInline ? <h2>{headingText}</h2> : <h1>{headingText}</h1>}
      </div>

      {(sessionName || patientName) && (
        <dl className="gate-meta">
          {patientName && (
            <div className="meta-item">
              <dt className="meta-label">{UI_TEXT.PATIENT_LABEL}</dt>
              <dd className="meta-value">{patientName}</dd>
            </div>
          )}
          {sessionName && (
            <div className="meta-item">
              <dt className="meta-label">{UI_TEXT.SESSION_LABEL}</dt>
              <dd className="meta-value">{sessionName}</dd>
            </div>
          )}
        </dl>
      )}

      {errorMessage && (
        <div
          id={errorId}
          className={`alert-banner ${isRateLimited ? 'alert-warning' : 'alert-danger'}`}
          role="alert"
        >
          <AlertCircle size={18} strokeWidth={1.75} aria-hidden="true" />
          <span className="tabular">
            {errorMessage}
            {typeof remainingAttempts === 'number' && !isRateLimited
              ? ` (${UI_TEXT.ATTEMPTS_REMAINING(remainingAttempts)})`
              : ''}
          </span>
        </div>
      )}

      <form className="gate-form" onSubmit={handleSubmit} noValidate>
        <div className="field-group">
          <label className="field-label" htmlFor={inputId}>
            {UI_TEXT.ACCESS_CODE_LABEL}
          </label>
          <input
            id={inputId}
            name="access_code"
            type="text"
            inputMode="text"
            autoComplete="one-time-code"
            autoCapitalize="characters"
            spellCheck={false}
            placeholder={UI_TEXT.ACCESS_CODE_PLACEHOLDER}
            value={codeValue}
            onChange={handleChange}
            disabled={isRateLimited || isSubmitting}
            aria-invalid={Boolean(errorMessage)}
            aria-describedby={errorMessage ? errorId : undefined}
            className={`field-input field-input-code ${errorMessage ? 'is-error' : ''}`}
          />
        </div>

        <div className="gate-actions">
          {onCancel && (
            <button
              type="button"
              className="btn btn-secondary"
              onClick={onCancel}
              disabled={isSubmitting}
            >
              {UI_TEXT.CANCEL}
            </button>
          )}
          <button type="submit" className="btn btn-primary" disabled={!canSubmit}>
            {isSubmitting ? (
              <Loader2 size={16} strokeWidth={2} className="spinner" aria-hidden="true" />
            ) : (
              <KeyRound size={16} strokeWidth={1.75} aria-hidden="true" />
            )}
            <span>{buttonText}</span>
          </button>
        </div>
      </form>
    </div>
  );

  if (isInline) return card;

  return <section className="gate-shell">{card}</section>;
}
