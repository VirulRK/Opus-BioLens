import React, { useEffect, useState } from 'react';
import {
  ArrowRight,
  Camera,
  CheckCircle2,
  Clock,
  FileText,
  FolderOpen,
  Image as ImageIcon,
  Printer,
  RefreshCw,
  ShieldCheck,
  Upload,
} from 'lucide-react';
import { Modal } from '../common/Modal';
import { useBioLens } from '../../context/BioLensContext';
import type { LabReportModel } from '../../types/biolens';

const STAGES = [
  '1. Report received & validated',
  '2. Extracting medical information (OCR)',
  '3. Stripping PII (Name, NIC, Phone Number)',
  '4. Encrypting & storing clinical data',
  '5. Generating AI insights & biomarker trends',
];

export const UploadReportModal: React.FC<{ onClose: () => void }> = ({ onClose }) => {
  const { state, addReport, updateReportProcessing, showToast } = useBioLens();
  const [sourceIdx, setSourceIdx] = useState(1);
  const [customFileName, setCustomFileName] = useState('');
  const [processingStage, setProcessingStage] = useState<number | null>(null);
  const [activeReportId, setActiveReportId] = useState<string | null>(null);
  const [createdTitle, setCreatedTitle] = useState('');

  useEffect(() => {
    if (processingStage === null || !activeReportId) return;

    const timer = setTimeout(() => {
      if (processingStage < 5) {
        setProcessingStage(processingStage + 1);
      } else {
        updateReportProcessing(activeReportId, {
          isProcessing: false,
          isAiAnalyzed: true,
          hasAiAnalysisFailed: false,
        });
        onClose();
        showToast('Report Processed', `'${createdTitle}' anonymized & analyzed.`);
      }
    }, 550);

    return () => clearTimeout(timer);
  }, [activeReportId, createdTitle, onClose, processingStage, showToast, updateReportProcessing]);

  const startPipeline = () => {
    const sourceLabel = sourceIdx === 0 ? 'Camera Scan' : sourceIdx === 1 ? 'PDF Upload' : 'Image Gallery';
    const reportId = `REP-0${state.reports.length + 1}`;
    const title = customFileName
      ? customFileName.replace(/\.[^.]+$/, '')
      : 'HbA1c & Fasting Lipid Profile';

    const newReport: LabReportModel = {
      id: reportId,
      title,
      labName: 'Lanka Hospitals Diagnostics',
      date: '25 OCT 2026',
      source: sourceLabel,
      abnormalCount: 1,
      totalBiomarkers: 4,
      isProcessing: true,
      isAiAnalyzed: false,
      hasAiAnalysisFailed: false,
      aiSummaryBullets: [
        'HbA1c measured at 6.1%, indicating an early pre-diabetic glycemic range.',
        'PII credentials were automatically stripped before OCR parsing.',
        'Triglyceride levels are optimal at 118 mg/dL.',
      ],
      biomarkers: [
        {
          name: 'HbA1c',
          value: 6.1,
          unit: '%',
          refMin: 4.0,
          refMax: 5.6,
          refIntervalText: '4.0 - 5.6',
          isHigh: true,
        },
        {
          name: 'Total Cholesterol',
          value: 185,
          unit: 'mg/dL',
          refMin: 125,
          refMax: 200,
          refIntervalText: '125 - 200',
        },
      ],
    };

    addReport(newReport);
    setActiveReportId(reportId);
    setCreatedTitle(title);
    setProcessingStage(1);
  };

  const sourceOpts = [
    { idx: 0, icon: <Camera size={22} />, title: 'Photo', sub: 'Camera Scan' },
    { idx: 1, icon: <FileText size={22} />, title: 'PDF File', sub: 'Document' },
    { idx: 2, icon: <ImageIcon size={22} />, title: 'Image', sub: 'Gallery / JPG' },
  ];

  return (
    <Modal title="Upload Report" icon={<Upload size={22} />} onClose={onClose}>
      {processingStage === null ? (
        <>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3,1fr)', gap: 10, marginBottom: 16 }}>
            {sourceOpts.map((o) => {
              const sel = sourceIdx === o.idx;
              return (
                <button
                  key={o.idx}
                  type="button"
                  className="bl-card"
                  style={{
                    padding: '16px 10px',
                    textAlign: 'center',
                    borderColor: sel ? 'var(--bl-forest)' : 'var(--bl-border)',
                    background: sel ? 'var(--bl-mint)' : '#fff',
                  }}
                  onClick={() => setSourceIdx(o.idx)}
                >
                  <div
                    style={{
                      width: 44,
                      height: 44,
                      borderRadius: '50%',
                      background: sel ? '#fff' : 'var(--bl-bg)',
                      color: sel ? 'var(--bl-forest)' : 'var(--bl-text-secondary)',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      margin: '0 auto 8px',
                    }}
                  >
                    {o.icon}
                  </div>
                  <div style={{ fontSize: 14, fontWeight: 800, color: sel ? 'var(--bl-forest)' : 'var(--bl-text)' }}>
                    {o.title}
                  </div>
                  <div style={{ fontSize: 12, color: 'var(--bl-text-muted)' }}>{o.sub}</div>
                </button>
              );
            })}
          </div>

          <label
            className="bl-card-tinted"
            style={{
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              gap: 12,
              padding: '14px 16px',
              cursor: 'pointer',
              marginBottom: 16,
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: 10, minWidth: 0 }}>
              <span style={{ color: 'var(--bl-forest)', display: 'flex' }}>
                <FolderOpen size={18} />
              </span>
              <span
                style={{
                  fontSize: 13.5,
                  fontWeight: 700,
                  color: 'var(--bl-text)',
                  whiteSpace: 'nowrap',
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                }}
              >
                {customFileName || 'Optional: Choose a local PDF or lab image file'}
              </span>
            </div>
            <span className="pill pill-mint">Browse</span>
            <input
              type="file"
              accept=".pdf,image/*"
              style={{ display: 'none' }}
              onChange={(e) => {
                const file = e.target.files?.[0];
                if (file) setCustomFileName(file.name);
              }}
            />
          </label>

          <div
            style={{
              display: 'flex',
              alignItems: 'flex-start',
              gap: 10,
              fontSize: 12.5,
              color: 'var(--bl-text-muted)',
              lineHeight: 1.45,
              marginBottom: 20,
            }}
          >
            <span style={{ color: 'var(--bl-forest)', display: 'flex', marginTop: 2 }}>
              <ShieldCheck size={16} />
            </span>
            <span>
              <strong style={{ color: 'var(--bl-forest)' }}>Privacy Guaranteed:</strong> PII (Name, NIC,
              Phone) is automatically stripped before OCR and AI analysis.
            </span>
          </div>

          <button type="button" className="btn btn-primary btn-lg btn-block" onClick={startPipeline}>
            Process <ArrowRight size={18} />
          </button>
        </>
      ) : (
        <>
          <div style={{ fontSize: 19, fontWeight: 900, color: 'var(--bl-forest)', marginBottom: 4 }}>
            Processing Lab Report...
          </div>
          <div style={{ fontSize: 13.5, color: 'var(--bl-text-secondary)', marginBottom: 16 }}>
            Executing medical extraction and anonymization:
          </div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            {STAGES.map((label, i) => {
              const num = i + 1;
              const done = processingStage > num;
              const cur = processingStage === num;
              return (
                <div
                  key={label}
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    gap: 12,
                    padding: '12px 14px',
                    borderRadius: 16,
                    background: cur ? 'var(--bl-mint)' : '#fff',
                    border: `1.4px solid ${cur ? 'var(--bl-forest)' : 'var(--bl-border)'}`,
                  }}
                >
                  <span
                    style={{
                      color: done ? 'var(--bl-emerald)' : cur ? 'var(--bl-forest)' : 'var(--bl-border)',
                      display: 'flex',
                    }}
                  >
                    {done ? <CheckCircle2 size={20} /> : cur ? <RefreshCw size={18} /> : <Clock size={18} />}
                  </span>
                  <span
                    style={{
                      fontSize: 13.5,
                      fontWeight: cur ? 800 : 600,
                      color: cur ? 'var(--bl-forest)' : done ? 'var(--bl-text)' : 'var(--bl-text-muted)',
                    }}
                  >
                    {label}
                  </span>
                </div>
              );
            })}
          </div>
        </>
      )}
    </Modal>
  );
};

export const PrintPreviewModal: React.FC<{ report: LabReportModel; onClose: () => void }> = ({
  report,
  onClose,
}) => {
  const { currentUser, showToast } = useBioLens();

  return (
    <Modal title="Printable Report Preview" icon={<Printer size={22} />} wide onClose={onClose}>
      <div className="bl-card" style={{ border: '1.6px solid rgba(27,94,32,0.3)', padding: 22, marginBottom: 18 }}>
        <div
          style={{
            background: 'var(--bl-forest)',
            color: '#fff',
            borderRadius: 16,
            padding: '12px 16px',
            textAlign: 'center',
            fontSize: 12,
            fontWeight: 800,
            letterSpacing: 0.6,
            lineHeight: 1.4,
            marginBottom: 18,
          }}
        >
          AI-GENERATED SUPPLEMENTARY INFORMATION
          <br />
          NOT AN OFFICIAL LAB REPORT
        </div>

        <div
          style={{
            display: 'grid',
            gridTemplateColumns: 'repeat(2,1fr)',
            gap: '8px 16px',
            fontSize: 13.5,
            marginBottom: 14,
          }}
        >
          <div>
            <strong>Patient:</strong> {currentUser.fullName}
          </div>
          <div>
            <strong>Test Date:</strong> {report.date}
          </div>
          <div style={{ color: 'var(--bl-text-secondary)' }}>
            <strong>Source Lab:</strong> {report.labName}
          </div>
          <div style={{ color: 'var(--bl-text-secondary)' }}>
            <strong>Generated:</strong> 28 Oct 2026
          </div>
        </div>

        <hr style={{ border: 'none', borderTop: '1px solid var(--bl-border)', margin: '14px 0' }} />

        <div style={{ fontSize: 16, fontWeight: 800, marginBottom: 8 }}>Plain-Language Summary</div>
        <ul style={{ margin: '0 0 16px', paddingLeft: 18, color: 'var(--bl-text-secondary)', fontSize: 14, lineHeight: 1.5 }}>
          {report.aiSummaryBullets.map((b, i) => (
            <li key={i}>{b}</li>
          ))}
        </ul>

        <div
          style={{
            background: 'var(--bl-attention-light)',
            border: '1px solid rgba(180,83,9,0.3)',
            borderRadius: 14,
            padding: '12px 14px',
            display: 'flex',
            gap: 10,
            alignItems: 'flex-start',
          }}
        >
          <span>⚠️</span>
          <span style={{ fontSize: 13, color: 'var(--bl-attention)', fontWeight: 600, lineHeight: 1.4 }}>
            Mandatory Disclaimer: Generated by BioLens AI for educational purposes only. Always consult a
            qualified physician for clinical diagnosis.
          </span>
        </div>
      </div>

      <button
        type="button"
        className="btn btn-primary btn-lg btn-block"
        onClick={() => {
          onClose();
          window.print();
          showToast('Supplementary PDF Ready', 'Print dialog opened for your supplementary report.');
        }}
      >
        <Printer size={18} /> Download / Print Supplementary PDF
      </button>
    </Modal>
  );
};
