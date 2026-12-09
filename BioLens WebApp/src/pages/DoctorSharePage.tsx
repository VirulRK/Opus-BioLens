import React, { useState } from 'react';
import {
  ArrowLeftRight,
  Calendar,
  Clock,
  Edit3,
  ExternalLink,
  FileText,
  Minus,
  Plus,
  QrCode,
  X,
} from 'lucide-react';
import { SelectReportsModal } from '../components/common/SelectReportsModal';
import { useBioLens } from '../context/BioLensContext';

export const DoctorSharePage: React.FC = () => {
  const {
    state,
    isViewOnlyMode,
    setSelectedShareReportIds,
    toggleSelectedShareReportId,
    generateDoctorPass,
    revokeDoctorPass,
    setScreen,
    setActiveModal,
    showToast,
  } = useBioLens();

  const [isCustomDuration, setIsCustomDuration] = useState(false);
  const [presetDuration, setPresetDuration] = useState('24 Hours');
  const [customValue, setCustomValue] = useState(3);
  const [customUnit, setCustomUnit] = useState<'Hours' | 'Days' | 'Weeks'>('Days');
  const [showReportPicker, setShowReportPicker] = useState(false);

  const selectedReports = state.reports.filter((r) => state.selectedShareReportIds.includes(r.id));
  const effectiveDuration = isCustomDuration ? `${customValue} ${customUnit}` : presetDuration;

  const handleGenerate = () => {
    if (isViewOnlyMode) {
      showToast(
        'Restricted in View-Only Mode',
        'Generating doctor passes is restricted in View-Only mode.',
        'warning'
      );
      return;
    }
    const pass = generateDoctorPass(
      selectedReports.length,
      effectiveDuration,
      selectedReports.map((r) => r.title)
    );
    setActiveModal({ type: 'qrPass', pass });
  };

  return (
    <div className="page-container">
      <div className="page-title-block">
        <h1 className="page-title">Doctor Share</h1>
        <p className="page-subtitle">
          Generate secure, expiring QR passes and access links for doctor visits.
        </p>
      </div>

      <div className="split-layout">
        {/* Left Column */}
        <div style={{ display: 'flex', flexDirection: 'column', gap: 22 }}>
          <section className="bl-card">
            <div className="section-header">
              <h3 className="section-title">Selected Reports</h3>
              <button
                type="button"
                className="btn btn-sm btn-mint"
                onClick={() => setShowReportPicker(true)}
              >
                <ArrowLeftRight size={15} />{' '}
                {selectedReports.length ? `Change (${selectedReports.length})` : 'Select'}
              </button>
            </div>

            {selectedReports.length === 0 ? (
              <button
                type="button"
                className="bl-card-tinted"
                style={{ width: '100%', textAlign: 'center', padding: '28px 18px', cursor: 'pointer' }}
                onClick={() => setShowReportPicker(true)}
              >
                <div
                  style={{
                    width: 48,
                    height: 48,
                    borderRadius: 16,
                    background: 'var(--bl-mint)',
                    color: 'var(--bl-forest)',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    margin: '0 auto 10px',
                  }}
                >
                  <FileText size={24} />
                </div>
                <div style={{ fontSize: 15, fontWeight: 800 }}>No Reports Selected</div>
                <div style={{ fontSize: 13, color: 'var(--bl-text-muted)', marginTop: 4 }}>
                  Click here to choose lab reports to share with your doctor
                </div>
              </button>
            ) : (
              <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                {selectedReports.map((r) => (
                  <div
                    key={r.id}
                    className="bl-card"
                    style={{
                      padding: '13px 15px',
                      display: 'flex',
                      alignItems: 'center',
                      gap: 12,
                      borderColor: 'rgba(27,94,32,0.22)',
                    }}
                  >
                    <div
                      style={{
                        width: 42,
                        height: 42,
                        borderRadius: 13,
                        background: 'var(--bl-mint)',
                        color: 'var(--bl-forest)',
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        flexShrink: 0,
                      }}
                    >
                      <FileText size={20} />
                    </div>
                    <div style={{ flex: 1, minWidth: 0 }}>
                      <div
                        style={{
                          fontSize: 14.5,
                          fontWeight: 800,
                          whiteSpace: 'nowrap',
                          overflow: 'hidden',
                          textOverflow: 'ellipsis',
                        }}
                      >
                        {r.title}
                      </div>
                      <div style={{ fontSize: 12.5, color: 'var(--bl-text-secondary)', marginTop: 2 }}>
                        {r.date} • {r.labName}
                      </div>
                    </div>
                    <button
                      type="button"
                      className="icon-btn"
                      style={{ width: 32, height: 32 }}
                      aria-label="Remove report"
                      onClick={() => toggleSelectedShareReportId(r.id)}
                    >
                      <X size={15} />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </section>

          <section className="bl-card">
            <div className="section-header" style={{ flexWrap: 'wrap' }}>
              <h3 className="section-title">Set Validity Duration</h3>
              <div className="segmented">
                <button
                  type="button"
                  className={`segmented-btn ${!isCustomDuration ? 'active' : ''}`}
                  onClick={() => setIsCustomDuration(false)}
                >
                  Presets
                </button>
                <button
                  type="button"
                  className={`segmented-btn ${isCustomDuration ? 'active' : ''}`}
                  onClick={() => setIsCustomDuration(true)}
                >
                  Custom Time
                </button>
              </div>
            </div>

            {!isCustomDuration ? (
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3,1fr)', gap: 10, marginBottom: 18 }}>
                {[
                  { label: '1 Hour', icon: <Clock size={18} /> },
                  { label: '24 Hours', icon: <Calendar size={18} /> },
                  { label: '7 Days', icon: <Calendar size={18} /> },
                ].map((p) => {
                  const sel = presetDuration === p.label;
                  return (
                    <button
                      key={p.label}
                      type="button"
                      className="bl-card"
                      style={{
                        padding: '14px 10px',
                        textAlign: 'center',
                        background: sel ? 'var(--bl-forest)' : '#fff',
                        color: sel ? '#fff' : 'var(--bl-text)',
                        borderColor: sel ? 'var(--bl-forest)' : 'var(--bl-border)',
                      }}
                      onClick={() => setPresetDuration(p.label)}
                    >
                      <div style={{ display: 'flex', justifyContent: 'center', marginBottom: 6 }}>{p.icon}</div>
                      <div style={{ fontSize: 13.5, fontWeight: 800 }}>{p.label}</div>
                    </button>
                  );
                })}
              </div>
            ) : (
              <div className="bl-card-tinted" style={{ padding: 16, marginBottom: 18 }}>
                <div
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                    marginBottom: 14,
                  }}
                >
                  <strong style={{ fontSize: 14.5 }}>Set Custom Duration</strong>
                  <span className="pill pill-mint">
                    {customValue} {customUnit}
                  </span>
                </div>
                <div
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                    gap: 12,
                    flexWrap: 'wrap',
                    marginBottom: 12,
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                    <button
                      type="button"
                      className="icon-btn"
                      onClick={() => setCustomValue((v) => Math.max(1, v - 1))}
                    >
                      <Minus size={18} />
                    </button>
                    <span
                      style={{
                        fontSize: 24,
                        fontWeight: 900,
                        color: 'var(--bl-forest)',
                        minWidth: 36,
                        textAlign: 'center',
                      }}
                    >
                      {customValue}
                    </span>
                    <button
                      type="button"
                      className="icon-btn"
                      onClick={() => setCustomValue((v) => v + 1)}
                    >
                      <Plus size={18} />
                    </button>
                  </div>
                  <div className="segmented">
                    {(['Hours', 'Days', 'Weeks'] as const).map((u) => (
                      <button
                        key={u}
                        type="button"
                        className={`segmented-btn ${customUnit === u ? 'active' : ''}`}
                        onClick={() => setCustomUnit(u)}
                      >
                        {u}
                      </button>
                    ))}
                  </div>
                </div>
                <div style={{ fontSize: 12.5, color: 'var(--bl-text-muted)', lineHeight: 1.4 }}>
                  The generated pass link and QR code will remain valid for exactly {customValue} {customUnit}{' '}
                  from creation.
                </div>
              </div>
            )}

            <button
              type="button"
              className="btn btn-primary btn-lg btn-block"
              disabled={selectedReports.length === 0}
              onClick={handleGenerate}
            >
              <QrCode size={20} /> Generate Pass ({effectiveDuration})
            </button>
          </section>
        </div>

        {/* Right Column: Active Passes */}
        <section>
          <div className="section-header">
            <h3 className="section-title">Active Shared Reports</h3>
            <span className="pill pill-mint">
              {state.doctorPasses.filter((p) => !p.isRevoked).length} Active
            </span>
          </div>

          <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
            {state.doctorPasses.map((pass, idx) => (
              <div
                key={pass.id}
                className={pass.isRevoked ? 'bl-card' : 'bl-card-tinted'}
                style={{
                  opacity: pass.isRevoked ? 0.82 : 1,
                  borderColor: pass.isRevoked ? 'var(--bl-border)' : 'rgba(27,94,32,0.25)',
                }}
              >
                <div
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                    marginBottom: 8,
                  }}
                >
                  <span
                    style={{
                      fontSize: 17,
                      fontWeight: 900,
                      color: pass.isRevoked ? 'var(--bl-text-secondary)' : 'var(--bl-forest)',
                    }}
                  >
                    Session {idx + 1}
                  </span>
                  <span className={`pill ${pass.isRevoked ? 'pill-neutral' : 'pill-mint'}`}>
                    {pass.isRevoked ? 'Inactive' : 'Active'}
                  </span>
                </div>
                <div
                  style={{
                    fontSize: 13.5,
                    color: 'var(--bl-text-secondary)',
                    fontWeight: 600,
                    marginBottom: 14,
                  }}
                >
                  {pass.reportsCount} Laboratory Records Shared •{' '}
                  {pass.isRevoked ? 'Session Inactive' : pass.timeRemaining}
                </div>
                <hr style={{ border: 'none', borderTop: '1px solid var(--bl-border)', margin: '0 0 14px' }} />
                <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                  <button
                    type="button"
                    className="btn btn-sm btn-outline-forest"
                    disabled={pass.isRevoked}
                    style={pass.isRevoked ? { opacity: 0.45 } : undefined}
                    onClick={() => setActiveModal({ type: 'qrPass', pass })}
                  >
                    <QrCode size={15} /> Show QR
                  </button>
                  {!pass.isRevoked && (
                    <button
                      type="button"
                      className="btn btn-sm btn-outline-forest"
                      onClick={() => setActiveModal({ type: 'editPass', pass })}
                    >
                      <Edit3 size={14} /> Edit
                    </button>
                  )}
                  <button
                    type="button"
                    className="btn btn-sm btn-outline"
                    onClick={() => setScreen('doctorPortal', { doctorPortalPassId: pass.id })}
                  >
                    <ExternalLink size={14} /> Preview
                  </button>
                  {!pass.isRevoked ? (
                    <button
                      type="button"
                      className="btn btn-sm btn-danger-soft"
                      onClick={() => {
                        revokeDoctorPass(pass.id);
                        showToast('Session Revoked', 'Doctor access link has been deactivated.', 'warning');
                      }}
                    >
                      Revoke
                    </button>
                  ) : (
                    <button
                      type="button"
                      className="btn btn-sm btn-mint"
                      onClick={() => setActiveModal({ type: 'reactivatePass', pass })}
                    >
                      Reactivate
                    </button>
                  )}
                </div>
              </div>
            ))}
          </div>
        </section>
      </div>

      {showReportPicker && (
        <SelectReportsModal
          title="Select Reports to Share"
          initialIds={state.selectedShareReportIds}
          onClose={() => setShowReportPicker(false)}
          onConfirm={(chosen) => {
            setSelectedShareReportIds(chosen.map((r) => r.id));
            setShowReportPicker(false);
          }}
        />
      )}
    </div>
  );
};
