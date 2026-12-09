import React from 'react';
import { ArrowLeft, Download, FileText, ShieldCheck } from 'lucide-react';
import { BiomarkerRangeBar } from '../components/charts/BiomarkerRangeBar';
import { useBioLens } from '../context/BioLensContext';

export const DoctorPortalPage: React.FC = () => {
  const { state, currentUser, setTab, showToast } = useBioLens();

  const passIdx = state.doctorPasses.findIndex((p) => p.id === state.doctorPortalPassId);
  const pass = passIdx !== -1 ? state.doctorPasses[passIdx] : state.doctorPasses[0];
  const sessionTitle = `Session ${passIdx !== -1 ? passIdx + 1 : 1}`;

  const sharedReports = pass
    ? state.reports.filter((r) =>
        pass.reportTitles.some(
          (t) =>
            r.title.toLowerCase().includes(t.toLowerCase()) ||
            t.toLowerCase().includes(r.title.toLowerCase())
        )
      )
    : [];
  const displayReports = sharedReports.length ? sharedReports : state.reports.slice(0, 2);

  return (
    <div className="ambient-canvas">
      <div style={{ background: 'var(--bl-forest)', color: '#fff', padding: '18px 32px', position: 'sticky', top: 0, zIndex: 20 }}>
        <div
          style={{
            maxWidth: 1100,
            margin: '0 auto',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            gap: 14,
            flexWrap: 'wrap',
          }}
        >
          <div>
            <span
              style={{
                display: 'inline-block',
                background: 'rgba(255,255,255,0.16)',
                padding: '4px 10px',
                borderRadius: 10,
                fontSize: 11,
                fontWeight: 800,
                letterSpacing: 0.8,
              }}
            >
              EXTERNAL DOCTOR READ-ONLY PORTAL • {sessionTitle}
            </span>
            <div style={{ fontSize: 18, fontWeight: 800, marginTop: 6 }}>
              Patient: {currentUser.fullName} • Verified Records
            </div>
          </div>
          <button
            type="button"
            className="btn btn-sm"
            style={{ background: 'rgba(255,255,255,0.2)', color: '#fff' }}
            onClick={() => setTab('doctorShare')}
          >
            <ArrowLeft size={16} /> Back to Doctor Share
          </button>
        </div>
      </div>

      <div className="page-container" style={{ maxWidth: 1100 }}>
        <div
          className="bl-card"
          style={{
            background: 'var(--bl-mint)',
            borderColor: 'rgba(27,94,32,0.18)',
            display: 'flex',
            alignItems: 'flex-start',
            gap: 14,
            marginBottom: 24,
          }}
        >
          <span style={{ color: 'var(--bl-forest)', display: 'flex', marginTop: 2 }}>
            <ShieldCheck size={24} />
          </span>
          <div style={{ fontSize: 14, color: 'var(--bl-text-secondary)', lineHeight: 1.45 }}>
            <strong style={{ color: 'var(--bl-forest)' }}>Unbiased Clinical View:</strong> Displays only
            certified laboratory measurements and original files. AI interpretations are strictly excluded to
            preserve independent physician judgment.
          </div>
        </div>

        {displayReports.map((r, i) => (
          <div key={r.id} className="bl-card-tinted" style={{ padding: 24, marginBottom: 22 }}>
            <div
              style={{
                display: 'flex',
                alignItems: 'flex-start',
                justifyContent: 'space-between',
                gap: 12,
                flexWrap: 'wrap',
                marginBottom: 6,
              }}
            >
              <div>
                <span className="pill pill-forest" style={{ fontSize: 11, marginBottom: 8 }}>
                  REPORT #{i + 1}
                </span>
                <h2 style={{ margin: 0, fontSize: 20, fontWeight: 900 }}>{r.title}</h2>
              </div>
              <span className="pill pill-mint">{r.date}</span>
            </div>
            <div style={{ fontSize: 13.5, color: 'var(--bl-text-secondary)', fontWeight: 600, marginBottom: 16 }}>
              {r.labName}
            </div>

            <div
              className="bl-card"
              style={{ padding: '14px 16px', display: 'flex', alignItems: 'center', gap: 12, marginBottom: 18 }}
            >
              <div
                style={{
                  width: 42,
                  height: 42,
                  borderRadius: 12,
                  background: 'var(--bl-danger-light)',
                  color: 'var(--bl-danger)',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  flexShrink: 0,
                }}
              >
                <FileText size={22} />
              </div>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div
                  style={{
                    fontSize: 14,
                    fontWeight: 800,
                    whiteSpace: 'nowrap',
                    overflow: 'hidden',
                    textOverflow: 'ellipsis',
                  }}
                >
                  {r.title.replace(/\s+/g, '_')}.pdf
                </div>
                <div style={{ fontSize: 12, color: 'var(--bl-text-muted)' }}>
                  Original Certified Laboratory Document • 2.4 MB
                </div>
              </div>
              <button
                type="button"
                className="btn btn-sm btn-mint"
                onClick={() =>
                  showToast('Certified PDF', `Downloading original PDF for ${r.title}...`)
                }
              >
                <Download size={15} /> Download
              </button>
            </div>

            <div
              style={{
                display: 'flex',
                justifyContent: 'space-between',
                alignItems: 'center',
                marginBottom: 10,
              }}
            >
              <strong style={{ fontSize: 15, color: 'var(--bl-forest)' }}>
                Extracted Biomarkers ({r.biomarkers.length})
              </strong>
              <span style={{ fontSize: 12, color: 'var(--bl-text-muted)', fontWeight: 600 }}>
                Verified Value / Reference Range
              </span>
            </div>

            {r.biomarkers.length === 0 ? (
              <div style={{ fontSize: 13, color: 'var(--bl-text-muted)', padding: '10px 0' }}>
                No quantitative discrete biomarkers extracted from this document.
              </div>
            ) : (
              <div className="bento-grid-2">
                {r.biomarkers.map((b) => (
                  <div
                    key={b.name}
                    className="bl-card"
                    style={{
                      padding: 14,
                      borderColor: b.isHigh ? 'rgba(220,38,38,0.35)' : 'var(--bl-border)',
                    }}
                  >
                    <div
                      style={{
                        display: 'flex',
                        justifyContent: 'space-between',
                        alignItems: 'baseline',
                        gap: 8,
                        marginBottom: 8,
                      }}
                    >
                      <strong style={{ fontSize: 14 }}>{b.name}</strong>
                      <span
                        style={{
                          fontSize: 13.5,
                          fontWeight: 900,
                          color: b.isHigh ? 'var(--bl-danger)' : 'var(--bl-forest)',
                        }}
                      >
                        {b.value} {b.unit}{' '}
                        <span style={{ fontWeight: 500, color: 'var(--bl-text-muted)', fontSize: 12 }}>
                          (Ref: {b.refIntervalText})
                        </span>
                      </span>
                    </div>
                    <BiomarkerRangeBar biomarker={b} />
                  </div>
                ))}
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
};
