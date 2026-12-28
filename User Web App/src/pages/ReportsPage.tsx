import React, { useMemo, useState } from 'react';
import { AlertTriangle, Building2, FileText, Search, Trash2, Upload, X } from 'lucide-react';
import { Modal } from '../components/common/Modal';
import { useBioLens } from '../context/BioLensContext';
import type { LabReportModel } from '../types/biolens';

const REFERENCE_DATE = new Date(2026, 9, 28);
const MONTHS: Record<string, number> = {
  JAN: 0, FEB: 1, MAR: 2, APR: 3, MAY: 4, JUN: 5,
  JUL: 6, AUG: 7, SEP: 8, OCT: 9, NOV: 10, DEC: 11,
};
const MONTH_NAMES = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

const BIOMARKER_SUGGESTIONS = ['Fasting Glucose', 'HbA1c', 'Lipid Panel', 'Cholesterol', 'Vitamin D', 'Thyroid TSH', 'Hemoglobin'];
const LAB_SUGGESTIONS = ['Asiri Health', 'Nawaloka', 'Lanka Hospitals', 'Durdans Hospital'];
const STATUS_SUGGESTIONS = ['All Reports', 'Needs Attention', 'Lab Delivered', 'AI Analyzed'];

function parseReportDate(str: string): Date | null {
  const parts = (str || '').trim().split(/\s+/);
  if (parts.length !== 3) return null;
  const day = parseInt(parts[0], 10) || 1;
  const mon = MONTHS[parts[1].toUpperCase()] ?? 0;
  const yr = parseInt(parts[2], 10) || 2026;
  return new Date(yr, mon, day);
}

function daysDiff(d: Date | null): number {
  if (!d) return 999;
  return Math.floor((REFERENCE_DATE.getTime() - d.getTime()) / (1000 * 60 * 60 * 24));
}

function isWithin7Days(r: LabReportModel): boolean {
  const diff = daysDiff(parseReportDate(r.date));
  return diff >= 0 && diff <= 7;
}

function getGroupName(r: LabReportModel): string {
  const d = parseReportDate(r.date);
  if (!d) return 'Older Archives';
  const diff = daysDiff(d);
  if (diff >= 0 && diff <= 7) return '7 days ago';
  if (diff > 7 && diff <= 45) return '1 month ago';
  return `${MONTH_NAMES[d.getMonth()]} ${d.getFullYear()}`;
}

export const ReportsPage: React.FC = () => {
  const { state, isViewOnlyMode, setScreen, setActiveModal, removeReport, showToast } = useBioLens();

  const [selectedFilter, setSelectedFilter] = useState('All Reports');
  const [searchQuery, setSearchQuery] = useState('');
  const [showAllReports, setShowAllReports] = useState(false);
  const [searchExpanded, setSearchExpanded] = useState(false);
  const [deleteTarget, setDeleteTarget] = useState<LabReportModel | null>(null);

  const filtered = useMemo(() => {
    return state.reports.filter((r) => {
      if (searchQuery) {
        const q = searchQuery.toLowerCase();
        const hit =
          r.title.toLowerCase().includes(q) ||
          r.labName.toLowerCase().includes(q) ||
          r.source.toLowerCase().includes(q) ||
          r.biomarkers.some((b) => b.name.toLowerCase().includes(q));
        if (!hit) return false;
      }
      if (selectedFilter === 'Needs Attention') return r.abnormalCount > 0;
      if (selectedFilter === 'Lab Delivered') return r.source === 'Lab Delivered';
      if (selectedFilter === 'AI Analyzed') return Boolean(r.isAiAnalyzed);
      if (selectedFilter !== 'All Reports') {
        const f = selectedFilter.toLowerCase();
        return (
          r.title.toLowerCase().includes(f) ||
          r.labName.toLowerCase().includes(f) ||
          r.biomarkers.some((b) => b.name.toLowerCase().includes(f))
        );
      }
      return true;
    });
  }, [searchQuery, selectedFilter, state.reports]);

  const displayAllGrouped = showAllReports || Boolean(searchQuery) || selectedFilter !== 'All Reports';
  const displayed = displayAllGrouped ? filtered : filtered.filter(isWithin7Days);

  const groupedEntries = useMemo(() => {
    const groups: Record<string, LabReportModel[]> = {};
    displayed.forEach((r) => {
      const k = getGroupName(r);
      groups[k] = groups[k] || [];
      groups[k].push(r);
    });
    return Object.entries(groups);
  }, [displayed]);

  const selectSuggestion = (sug: string) => {
    if (selectedFilter === sug) {
      setSelectedFilter('All Reports');
      setSearchQuery('');
    } else {
      setSelectedFilter(sug);
      setSearchQuery(STATUS_SUGGESTIONS.includes(sug) ? '' : sug);
    }
  };

  const renderCard = (r: LabReportModel) => {
    const isAbnormal = r.abnormalCount > 0;
    const isUserUpload = r.source === 'Manual Upload' || r.source.includes('Upload') || r.source.includes('Scan');
    return (
      <div
        key={r.id}
        className={`${isAbnormal ? 'bl-card-danger' : 'bl-card-tinted'} bl-card-clickable`}
        style={{ marginBottom: 12, display: 'flex', alignItems: 'center', gap: 16 }}
        onClick={() => setScreen('reportDetail', { selectedReportId: r.id })}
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
            flexShrink: 0,
          }}
        >
          <FileText size={24} />
        </div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div
            style={{
              fontSize: 15.5,
              fontWeight: 800,
              color: 'var(--bl-text)',
              whiteSpace: 'nowrap',
              overflow: 'hidden',
              textOverflow: 'ellipsis',
            }}
          >
            {r.title}
          </div>
          <div style={{ fontSize: 13, fontWeight: 700, color: 'var(--bl-forest)', marginTop: 2 }}>
            {r.labName}
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap', marginTop: 5 }}>
            <span style={{ fontSize: 12.5, color: 'var(--bl-text-secondary)', fontWeight: 600 }}>
              {r.date}
            </span>
            {isUserUpload ? (
              <span className="pill pill-teal" style={{ fontSize: 11 }}>
                Uploaded by you
              </span>
            ) : (
              <span className="pill pill-mint" style={{ fontSize: 11 }}>
                Lab Delivered
              </span>
            )}
            {r.hasAiAnalysisFailed ? (
              <span className="pill pill-danger" style={{ fontSize: 11 }}>
                OCR Failed
              </span>
            ) : r.isAiAnalyzed ? (
              <span className="pill pill-mint" style={{ fontSize: 11 }}>
                ✓ AI Analyzed
              </span>
            ) : (
              <span className="pill pill-neutral" style={{ fontSize: 11 }}>
                Processing...
              </span>
            )}
          </div>
        </div>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexShrink: 0 }}>
          <span className={`pill ${isAbnormal ? 'pill-danger' : 'pill-mint'}`}>
            {isAbnormal ? `${r.abnormalCount} Review` : 'Optimal'}
          </span>
          <button
            type="button"
            className="icon-btn"
            style={{ width: 36, height: 36, color: 'var(--bl-danger)' }}
            title="Delete report"
            aria-label="Delete report"
            onClick={(e) => {
              e.stopPropagation();
              setDeleteTarget(r);
            }}
          >
            <Trash2 size={16} />
          </button>
        </div>
      </div>
    );
  };

  return (
    <div className="page-container">
      <div className="page-title-block">
        <h1 className="page-title">Medical Reports</h1>
        <p className="page-subtitle">
          Access, filter, and track verified clinical documents and AI analyses.
        </p>
      </div>

      {/* Upload Hero Card */}
      <div
        className="upload-hero"
        style={{ marginBottom: 22 }}
        onClick={() => {
          if (isViewOnlyMode) {
            showToast('Upload Restricted', 'Upload is restricted in View-Only caregiver mode.', 'warning');
          } else {
            setActiveModal({ type: 'uploadReport' });
          }
        }}
      >
        <div className="upload-hero-icon">
          <Upload size={28} />
        </div>
        <div style={{ fontSize: 21, fontWeight: 900, letterSpacing: -0.3 }}>Upload New Report</div>
        <div style={{ fontSize: 13.5, opacity: 0.9, fontWeight: 600, marginTop: 4 }}>
          Camera Scan, PDF Document or Image Gallery
        </div>
      </div>

      {/* Search Bar */}
      <div className="input-wrap" style={{ marginBottom: 12 }}>
        <span className="input-icon">
          <Search size={19} />
        </span>
        <input
          type="text"
          className="bl-input with-icon with-suffix"
          placeholder="Search records, biomarkers or labs..."
          value={searchQuery}
          onFocus={() => setSearchExpanded(true)}
          onChange={(e) => {
            const val = e.target.value;
            setSearchQuery(val);
            if (!val && !STATUS_SUGGESTIONS.includes(selectedFilter)) {
              setSelectedFilter('All Reports');
            }
          }}
        />
        {searchQuery && (
          <button
            type="button"
            className="input-suffix-btn"
            aria-label="Clear search"
            onClick={() => {
              setSearchQuery('');
              setSelectedFilter('All Reports');
            }}
          >
            <X size={16} />
          </button>
        )}
      </div>

      {/* Filter Suggestions */}
      {!searchExpanded && !searchQuery ? (
        <div className="chip-row" style={{ marginBottom: 22 }}>
          <button
            type="button"
            className={`chip ${selectedFilter === 'All Reports' ? 'active' : ''}`}
            onClick={() => selectSuggestion('All Reports')}
          >
            All Reports
          </button>
          <button
            type="button"
            className={`chip ${selectedFilter === 'Needs Attention' ? 'active' : ''}`}
            onClick={() => selectSuggestion('Needs Attention')}
          >
            <AlertTriangle size={15} /> Needs Attention
          </button>
          <button
            type="button"
            className={`chip ${selectedFilter === 'Lab Delivered' ? 'active' : ''}`}
            onClick={() => selectSuggestion('Lab Delivered')}
          >
            <Building2 size={15} /> Lab Delivered
          </button>
          <button type="button" className="chip" onClick={() => setSearchExpanded(true)}>
            <Search size={14} /> More Filters
          </button>
        </div>
      ) : (
        <div className="bl-card" style={{ padding: 16, marginBottom: 22, borderColor: 'rgba(27,94,32,0.22)' }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 }}>
            <span style={{ fontSize: 12.5, fontWeight: 800, color: 'var(--bl-text-secondary)' }}>Biomarkers</span>
            <button
              type="button"
              className="section-link"
              style={{ fontSize: 12 }}
              onClick={() => setSearchExpanded(false)}
            >
              Hide suggestions
            </button>
          </div>
          <div className="chip-row" style={{ marginBottom: 12 }}>
            {BIOMARKER_SUGGESTIONS.map((s) => (
              <button
                key={s}
                type="button"
                className={`chip ${selectedFilter === s ? 'active' : ''}`}
                style={{ padding: '6px 12px', fontSize: 12.5 }}
                onClick={() => selectSuggestion(s)}
              >
                {s}
              </button>
            ))}
          </div>

          <div style={{ fontSize: 12.5, fontWeight: 800, color: 'var(--bl-text-secondary)', margin: '10px 0 8px' }}>
            Diagnostic Labs
          </div>
          <div className="chip-row" style={{ marginBottom: 12 }}>
            {LAB_SUGGESTIONS.map((s) => (
              <button
                key={s}
                type="button"
                className={`chip ${selectedFilter === s ? 'active' : ''}`}
                style={{ padding: '6px 12px', fontSize: 12.5 }}
                onClick={() => selectSuggestion(s)}
              >
                {s}
              </button>
            ))}
          </div>

          <div style={{ fontSize: 12.5, fontWeight: 800, color: 'var(--bl-text-secondary)', margin: '10px 0 8px' }}>
            Quick Filter
          </div>
          <div className="chip-row">
            {STATUS_SUGGESTIONS.map((s) => (
              <button
                key={s}
                type="button"
                className={`chip ${selectedFilter === s ? 'active' : ''}`}
                style={{ padding: '6px 12px', fontSize: 12.5 }}
                onClick={() => selectSuggestion(s)}
              >
                {s}
              </button>
            ))}
          </div>
        </div>
      )}

      {/* Section Header */}
      <div className="section-header">
        <h3 className="section-title">
          {displayAllGrouped
            ? `All Reports (${displayed.length})`
            : `Reports in last 7 days (${displayed.length})`}
        </h3>
        <button
          type="button"
          className="section-link"
          onClick={() => setShowAllReports((v) => !v)}
        >
          {showAllReports ? 'Show Recent' : 'View All'}
        </button>
      </div>

      {displayed.length === 0 ? (
        <div
          className="bl-card"
          style={{ textAlign: 'center', padding: 36, color: 'var(--bl-text-muted)', fontWeight: 600 }}
        >
          No medical reports found for this filter or time range.
        </div>
      ) : displayAllGrouped ? (
        groupedEntries.map(([gTitle, items]) => (
          <div key={gTitle}>
            <div
              style={{
                fontSize: 13,
                fontWeight: 800,
                color: 'var(--bl-text-secondary)',
                letterSpacing: 0.3,
                margin: '16px 0 8px 4px',
              }}
            >
              {gTitle}
            </div>
            {items.map(renderCard)}
          </div>
        ))
      ) : (
        displayed.map(renderCard)
      )}

      {deleteTarget && (
        <Modal
          title="Delete Medical Report"
          icon={<Trash2 size={20} />}
          onClose={() => setDeleteTarget(null)}
        >
          <p style={{ margin: '0 0 20px', fontSize: 14.5, color: 'var(--bl-text-secondary)', lineHeight: 1.45 }}>
            Are you sure you want to remove <strong>{deleteTarget.title}</strong> from your records?
          </p>
          <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 10 }}>
            <button type="button" className="btn btn-outline" onClick={() => setDeleteTarget(null)}>
              Cancel
            </button>
            <button
              type="button"
              className="btn btn-danger"
              onClick={() => {
                removeReport(deleteTarget.id);
                showToast('Report Removed', `${deleteTarget.title} was deleted.`, 'warning');
                setDeleteTarget(null);
              }}
            >
              Remove Report
            </button>
          </div>
        </Modal>
      )}
    </div>
  );
};
