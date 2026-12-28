import React, { useState } from 'react';
import { Clock, Copy, Edit3, FileText, Link2, Minus, Plus, QrCode, RefreshCw } from 'lucide-react';
import { QrCodeSvg } from '../charts/QrCodeSvg';
import { Modal } from '../common/Modal';
import { useBioLens } from '../../context/BioLensContext';
import type { DoctorSharePassModel } from '../../types/biolens';

export const QrPassModal: React.FC<{ pass: DoctorSharePassModel; onClose: () => void }> = ({
  pass,
  onClose,
}) => {
  const { showToast } = useBioLens();

  const copy = (text: string, msg: string) => {
    if (navigator.clipboard) navigator.clipboard.writeText(text).catch(() => {});
    showToast('Copied to Clipboard', msg);
  };

  return (
    <Modal title="Doctor QR Pass" icon={<QrCode size={22} />} onClose={onClose}>
      <div style={{ textAlign: 'center' }}>
        <div
          className="pill pill-mint"
          style={{ width: '100%', justifyContent: 'center', padding: '10px 14px', fontSize: 12, marginBottom: 12 }}
        >
          <Clock size={16} /> {pass.expiryText.toUpperCase()} • {pass.timeRemaining}
        </div>

        <div className="bl-card" style={{ textAlign: 'left', padding: 14, background: 'var(--bl-bg)', marginBottom: 16 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 12.5, fontWeight: 800, marginBottom: 6 }}>
            <span style={{ color: 'var(--bl-forest)', display: 'flex' }}>
              <FileText size={15} />
            </span>
            <span>Shared Records ({pass.reportTitles.length}):</span>
          </div>
          <ul
            style={{
              margin: 0,
              paddingLeft: 18,
              fontSize: 12.5,
              fontWeight: 600,
              color: 'var(--bl-text-secondary)',
              display: 'flex',
              flexDirection: 'column',
              gap: 3,
            }}
          >
            {pass.reportTitles.map((t, i) => (
              <li key={i}>{t}</li>
            ))}
          </ul>
        </div>

        <div
          style={{
            display: 'inline-flex',
            flexDirection: 'column',
            alignItems: 'center',
            padding: '14px 18px',
            borderRadius: 22,
            border: '2.2px solid var(--bl-forest)',
            background: '#fff',
            boxShadow: '0 6px 18px rgba(27,94,32,0.12)',
            marginBottom: 12,
          }}
        >
          <QrCodeSvg seedText={pass.token} size={118} />
          <div
            style={{
              marginTop: 6,
              fontSize: 12,
              fontWeight: 900,
              color: 'var(--bl-forest)',
              letterSpacing: 1.1,
            }}
          >
            {pass.token}
          </div>
        </div>

        <div
          className="pill pill-mint"
          style={{ width: '100%', justifyContent: 'center', padding: '8px 14px', fontSize: 13.5, marginBottom: 8 }}
        >
          <Link2 size={15} /> {pass.shortUrl}
        </div>

        <div className="bl-card" style={{ background: 'var(--bl-bg)', padding: 10, marginBottom: 14 }}>
          <div style={{ fontSize: 10, fontWeight: 800, color: 'var(--bl-text-muted)', letterSpacing: 0.8 }}>
            ACCESS CODE
          </div>
          <div
            style={{
              fontFamily: 'var(--bl-mono)',
              fontSize: 20,
              fontWeight: 900,
              color: 'var(--bl-forest)',
              letterSpacing: 3.2,
              marginTop: 2,
            }}
          >
            {pass.otp}
          </div>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
          <button
            type="button"
            className="btn btn-outline-forest"
            onClick={() => copy(pass.shortUrl, `Link copied (${pass.shortUrl})`)}
          >
            <Link2 size={16} /> Copy Link
          </button>
          <button
            type="button"
            className="btn btn-primary"
            onClick={() => copy(pass.otp, `Access code copied (${pass.otp})`)}
          >
            <Copy size={16} /> Copy Code
          </button>
        </div>
      </div>
    </Modal>
  );
};

export const ReactivatePassModal: React.FC<{ pass: DoctorSharePassModel; onClose: () => void }> = ({
  pass,
  onClose,
}) => {
  const { reactivateDoctorPass, showToast } = useBioLens();
  const [selectedTime, setSelectedTime] = useState('24 Hours');

  return (
    <Modal title="Reactivate Session" icon={<RefreshCw size={21} />} onClose={onClose}>
      <p style={{ margin: '0 0 16px', fontSize: 14, color: 'var(--bl-text-secondary)' }}>
        Choose new validity duration to reactivate this doctor access link:
      </p>
      <div className="chip-row" style={{ marginBottom: 22 }}>
        {['1 Hour', '24 Hours', '7 Days', '14 Days'].map((d) => (
          <button
            key={d}
            type="button"
            className={`chip ${selectedTime === d ? 'active' : ''}`}
            onClick={() => setSelectedTime(d)}
          >
            {d}
          </button>
        ))}
      </div>
      <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 10 }}>
        <button type="button" className="btn btn-outline" onClick={onClose}>
          Cancel
        </button>
        <button
          type="button"
          className="btn btn-primary"
          onClick={() => {
            reactivateDoctorPass(pass.id, selectedTime);
            onClose();
            showToast('Session Reactivated', `Validity set to ${selectedTime}.`);
          }}
        >
          Reactivate
        </button>
      </div>
    </Modal>
  );
};

export const EditPassModal: React.FC<{ pass: DoctorSharePassModel; onClose: () => void }> = ({
  pass,
  onClose,
}) => {
  const { state, updateDoctorPass, showToast } = useBioLens();
  const allReports = state.reports;

  const [editedIds, setEditedIds] = useState<Set<string>>(() => {
    const initial = new Set<string>();
    allReports.forEach((r) => {
      if (
        pass.reportTitles.some(
          (t) =>
            r.title.toLowerCase().includes(t.toLowerCase()) ||
            t.toLowerCase().includes(r.title.toLowerCase())
        )
      ) {
        initial.add(r.id);
      }
    });
    if (initial.size === 0 && allReports.length > 0) initial.add(allReports[0].id);
    return initial;
  });

  const rawDur = pass.expiryText.replace(/^Expires in\s+/i, '').trim();
  const isPreset = ['1 Hour', '24 Hours', '7 Days', '14 Days', '30 Days'].includes(rawDur);
  const parts = rawDur.split(/\s+/);

  const [isCustom, setIsCustom] = useState(!isPreset && /^\d+\s+\w+/.test(rawDur));
  const [dur, setDur] = useState(isPreset ? rawDur : '24 Hours');
  const [cVal, setCVal] = useState(!isPreset ? parseInt(parts[0], 10) || 24 : 24);
  const [cUnit, setCUnit] = useState(!isPreset && parts[1] ? parts[1] : 'Hours');

  const allSel = editedIds.size === allReports.length;

  return (
    <Modal title="Edit Active Share Session" icon={<Edit3 size={21} />} wide onClose={onClose}>
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 10 }}>
        <strong style={{ fontSize: 15 }}>
          Shared Laboratory Records ({editedIds.size} of {allReports.length})
        </strong>
        <button
          type="button"
          className={`btn btn-sm ${allSel ? 'btn-primary' : 'btn-mint'}`}
          onClick={() => {
            if (allSel) setEditedIds(new Set());
            else setEditedIds(new Set(allReports.map((r) => r.id)));
          }}
        >
          {allSel ? 'Deselect All' : 'Select All'}
        </button>
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: 8, maxHeight: 220, overflowY: 'auto', marginBottom: 18 }}>
        {allReports.map((r) => {
          const inc = editedIds.has(r.id);
          return (
            <div
              key={r.id}
              className="bl-card"
              style={{
                padding: '12px 14px',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                gap: 12,
                cursor: 'pointer',
                borderColor: inc ? 'var(--bl-forest)' : 'var(--bl-border)',
                background: inc ? 'var(--bl-surface-tinted)' : '#fff',
              }}
              onClick={() => {
                setEditedIds((prev) => {
                  const next = new Set(prev);
                  if (next.has(r.id)) next.delete(r.id);
                  else next.add(r.id);
                  return next;
                });
              }}
            >
              <div style={{ minWidth: 0 }}>
                <div style={{ fontSize: 14, fontWeight: 800, color: inc ? 'var(--bl-forest)' : 'var(--bl-text)' }}>
                  {r.title}
                </div>
                <div style={{ fontSize: 12, color: 'var(--bl-text-secondary)' }}>
                  {r.date} • {r.labName}
                </div>
              </div>
              <button
                type="button"
                className={`bl-switch ${inc ? 'on' : ''}`}
                aria-label={`Toggle ${r.title}`}
              />
            </div>
          );
        })}
      </div>

      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 10 }}>
        <strong style={{ fontSize: 15 }}>Validity Duration</strong>
        <div className="segmented">
          <button
            type="button"
            className={`segmented-btn ${!isCustom ? 'active' : ''}`}
            onClick={() => setIsCustom(false)}
          >
            Presets
          </button>
          <button
            type="button"
            className={`segmented-btn ${isCustom ? 'active' : ''}`}
            onClick={() => setIsCustom(true)}
          >
            Custom Time
          </button>
        </div>
      </div>

      {!isCustom ? (
        <div className="chip-row" style={{ marginBottom: 20 }}>
          {['1 Hour', '24 Hours', '7 Days', '14 Days', '30 Days'].map((d) => (
            <button
              key={d}
              type="button"
              className={`chip ${dur === d ? 'active' : ''}`}
              onClick={() => setDur(d)}
            >
              {d}
            </button>
          ))}
        </div>
      ) : (
        <div
          className="bl-card-tinted"
          style={{
            padding: 14,
            marginBottom: 20,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            gap: 12,
            flexWrap: 'wrap',
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <button type="button" className="icon-btn" onClick={() => setCVal((v) => Math.max(1, v - 1))}>
              <Minus size={16} />
            </button>
            <strong style={{ fontSize: 20, color: 'var(--bl-forest)' }}>{cVal}</strong>
            <button type="button" className="icon-btn" onClick={() => setCVal((v) => v + 1)}>
              <Plus size={16} />
            </button>
          </div>
          <div className="segmented">
            {['Hours', 'Days', 'Weeks'].map((u) => (
              <button
                key={u}
                type="button"
                className={`segmented-btn ${cUnit === u ? 'active' : ''}`}
                onClick={() => setCUnit(u)}
              >
                {u}
              </button>
            ))}
          </div>
        </div>
      )}

      <button
        type="button"
        className="btn btn-primary btn-lg btn-block"
        disabled={editedIds.size === 0}
        onClick={() => {
          const titles = allReports.filter((r) => editedIds.has(r.id)).map((r) => r.title);
          const finalDur = isCustom ? `${cVal} ${cUnit}` : dur;
          updateDoctorPass(pass.id, {
            reportsCount: titles.length,
            duration: finalDur,
            reportTitles: titles,
          });
          onClose();
          showToast('Session Updated', `Updated to ${titles.length} report(s) • ${finalDur}.`);
        }}
      >
        Save Session Changes
      </button>
    </Modal>
  );
};
