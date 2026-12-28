import React, { useState } from 'react';
import {
  ArrowLeft,
  Calendar,
  CheckCircle2,
  ChevronDown,
  ChevronUp,
  Download,
  FileText,
  Printer,
  QrCode,
  ShieldCheck,
  Sparkles,
  User,
} from 'lucide-react';
import { BiomarkerRangeBar } from '../components/charts/BiomarkerRangeBar';
import { TrendLineChart } from '../components/charts/TrendLineChart';
import { useBioLens } from '../context/BioLensContext';

export const ReportDetailPage: React.FC = () => {
  const { state, setTab, setActiveModal, showToast } = useBioLens();
  const [pdfDropdownOpen, setPdfDropdownOpen] = useState(false);
  const [expandedBiomarker, setExpandedBiomarker] = useState<string | null>(null);

  const report = state.reports.find((r) => r.id === state.selectedReportId) || state.reports[0];

  if (!report) {
    return null;
  }

  const isLabDelivered = report.source === 'Lab Delivered';

  return (
    <div className="page-container" style={{ paddingBottom: 96 }}>
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 12,
          marginBottom: 18,
          flexWrap: 'wrap',
        }}
      >
        <button type="button" className="btn btn-outline" onClick={() => setTab('reports')}>
          <ArrowLeft size={18} /> Back to Reports
        </button>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexWrap: 'wrap' }}>
          <span className="pill pill-mint" style={{ padding: '7px 14px' }}>
            <ShieldCheck size={15} /> PII Anonymized
          </span>
          <button
            type="button"
            className="btn btn-outline"
            onClick={() => setActiveModal({ type: 'printPreview', report })}
          >
            <Printer size={16} /> Print Preview
          </button>
        </div>
      </div>

      {/* Main Title Card */}
      <div className="bl-card-tinted" style={{ marginBottom: 20, padding: 24 }}>
        <h1 style={{ margin: '0 0 10px', fontSize: 24, fontWeight: 900, letterSpacing: -0.4 }}>
          {report.title}
        </h1>
        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: 8,
            fontSize: 14,
            fontWeight: 800,
            color: isLabDelivered ? 'var(--bl-forest)' : 'var(--bl-teal)',
            marginBottom: 10,
          }}
        >
          {isLabDelivered ? <CheckCircle2 size={16} /> : <User size={16} />}
          <span>{isLabDelivered ? report.labName : `${report.labName} • Uploaded by you`}</span>
        </div>

        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            gap: 12,
            flexWrap: 'wrap',
            marginBottom: 18,
          }}
        >
          <span
            style={{
              display: 'inline-flex',
              alignItems: 'center',
              gap: 6,
              fontSize: 13.5,
              color: 'var(--bl-text-secondary)',
              fontWeight: 600,
            }}
          >
            <Calendar size={15} /> {report.date}
          </span>
          <span className="pill pill-mint">{report.totalBiomarkers} Biomarkers</span>
        </div>

        <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
          <button
            type="button"
            className={`btn ${pdfDropdownOpen ? 'btn-primary' : 'btn-mint'}`}
            style={{ flex: 1, minWidth: 160 }}
            onClick={() => setPdfDropdownOpen((v) => !v)}
          >
            <FileText size={17} /> Original PDF{' '}
            {pdfDropdownOpen ? <ChevronUp size={16} /> : <ChevronDown size={16} />}
          </button>
          <button
            type="button"
            className="btn btn-outline"
            style={{ flex: 1, minWidth: 160 }}
            onClick={() => {
              setTab('doctorShare', { preselectReportId: report.id });
              showToast('Ready to Share', `Added '${report.title}' to Doctor Share selection.`);
            }}
          >
            <QrCode size={17} /> Share with Doctor
          </button>
          <button
            type="button"
            className="btn btn-primary"
            style={{ flex: 1, minWidth: 190 }}
            onClick={() => setTab('chat', { chatContext: `${report.title} (${report.date})` })}
          >
            <Sparkles size={17} /> Ask AI About This Report
          </button>
        </div>

        {pdfDropdownOpen && (
          <div
            className="bl-card"
            style={{ marginTop: 16, padding: '14px 16px', display: 'flex', alignItems: 'center', gap: 14 }}
          >
            <div
              style={{
                width: 44,
                height: 44,
                borderRadius: 12,
                background: 'var(--bl-mint)',
                color: 'var(--bl-forest)',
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
                {report.labName.replace(/\s+/g, '_')}_Official_Result.pdf
              </div>
              <div style={{ fontSize: 12, color: 'var(--bl-text-muted)', marginTop: 2 }}>
                2.4 MB • Cryptographically Signed
              </div>
            </div>
            <button
              type="button"
              className="btn btn-primary btn-sm"
              onClick={() => showToast('Download Started', `Downloading '${report.title}.pdf'...`)}
            >
              <Download size={16} /> Download
            </button>
          </div>
        )}
      </div>

      {/* AI Summary Card */}
      <div className="ai-hero-card" style={{ marginBottom: 24 }}>
        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: 8,
            fontSize: 12.5,
            fontWeight: 800,
            letterSpacing: 1,
            opacity: 0.9,
            marginBottom: 14,
          }}
        >
          <Sparkles size={16} /> AI HEALTH SUMMARY
        </div>
        <ul
          style={{
            margin: 0,
            paddingLeft: 18,
            display: 'flex',
            flexDirection: 'column',
            gap: 10,
            fontSize: 14.5,
            lineHeight: 1.45,
          }}
        >
          {report.aiSummaryBullets.map((b, i) => (
            <li key={i}>{b}</li>
          ))}
        </ul>
        <hr style={{ border: 'none', borderTop: '1px solid rgba(255,255,255,0.2)', margin: '16px 0 10px' }} />
        <div style={{ fontSize: 12, opacity: 0.78, fontStyle: 'italic', lineHeight: 1.4 }}>
          Educational Insight: AI summary provides supplementary clinical context and does not replace professional
          medical diagnosis from your physician.
        </div>
      </div>

      {/* Extracted Biomarkers */}
      <div className="section-header">
        <h3 className="section-title">Extracted Biomarkers &amp; Range Bars</h3>
        <span style={{ fontSize: 12.5, color: 'var(--bl-text-muted)', fontWeight: 600 }}>
          Click any biomarker to view history
        </span>
      </div>

      {report.biomarkers.length === 0 ? (
        <div className="bl-card" style={{ textAlign: 'center', color: 'var(--bl-text-muted)' }}>
          No quantitative discrete biomarkers extracted from this document.
        </div>
      ) : (
        <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
          {report.biomarkers.map((bio) => {
            const isAbn = Boolean(bio.isHigh) || Boolean(bio.isLow);
            const isExp = expandedBiomarker === bio.name;
            return (
              <div
                key={bio.name}
                className={isAbn ? 'bl-card-danger' : 'bl-card-tinted'}
                style={{ padding: 0, overflow: 'hidden' }}
              >
                <button
                  type="button"
                  style={{ width: '100%', textAlign: 'left', padding: '18px 20px', display: 'block' }}
                  onClick={() => setExpandedBiomarker(isExp ? null : bio.name)}
                >
                  <div
                    style={{
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'space-between',
                      gap: 10,
                      marginBottom: 8,
                    }}
                  >
                    <span style={{ fontSize: 16, fontWeight: 800 }}>{bio.name}</span>
                    <span className={`pill ${isAbn ? 'pill-danger' : 'pill-mint'}`}>
                      {isAbn ? '⚠️ Review' : '✅ Normal'}
                    </span>
                  </div>
                  <div
                    style={{
                      display: 'flex',
                      alignItems: 'baseline',
                      justifyContent: 'space-between',
                      gap: 12,
                      marginBottom: 12,
                    }}
                  >
                    <span
                      style={{
                        fontSize: 21,
                        fontWeight: 900,
                        color: isAbn ? 'var(--bl-danger)' : 'var(--bl-forest)',
                      }}
                    >
                      {bio.value} {bio.unit}
                    </span>
                    <span style={{ fontSize: 13, color: 'var(--bl-text-muted)', fontWeight: 600 }}>
                      Ref: {bio.refIntervalText} {bio.unit}
                    </span>
                  </div>
                  <BiomarkerRangeBar biomarker={bio} />
                </button>

                {isExp && (
                  <div style={{ borderTop: '1px solid var(--bl-border)', padding: '16px 20px', background: '#fff' }}>
                    <TrendLineChart
                      biomarkerName={bio.name}
                      title={`${bio.name} History`}
                      refText={`Ref: ${bio.refIntervalText} ${bio.unit}`}
                    />
                  </div>
                )}
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
};
