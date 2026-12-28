import React, { useMemo, useState } from 'react';
import { Check, FileText, Search } from 'lucide-react';
import { useBioLens } from '../../context/BioLensContext';
import type { LabReportModel } from '../../types/biolens';
import { Modal } from './Modal';

interface SelectReportsModalProps {
  title?: string;
  initialIds: string[];
  onClose: () => void;
  onConfirm: (selected: LabReportModel[]) => void;
}

export const SelectReportsModal: React.FC<SelectReportsModalProps> = ({
  title = 'Select Reports',
  initialIds,
  onClose,
  onConfirm,
}) => {
  const { state } = useBioLens();
  const [selectedIds, setSelectedIds] = useState<Set<string>>(() => new Set(initialIds));
  const [filter, setFilter] = useState<'All Reports' | 'Needs Attention' | 'Lab Delivered'>('All Reports');
  const [query, setQuery] = useState('');

  const filtered = useMemo(() => {
    return state.reports.filter((r) => {
      if (query) {
        const q = query.toLowerCase();
        const hit =
          r.title.toLowerCase().includes(q) ||
          r.labName.toLowerCase().includes(q) ||
          r.biomarkers.some((b) => b.name.toLowerCase().includes(q));
        if (!hit) return false;
      }
      if (filter === 'Needs Attention') return r.abnormalCount > 0;
      if (filter === 'Lab Delivered') return r.source === 'Lab Delivered';
      return true;
    });
  }, [filter, query, state.reports]);

  const allSelected = filtered.length > 0 && filtered.every((r) => selectedIds.has(r.id));

  const toggleAll = () => {
    const next = new Set(selectedIds);
    if (allSelected) filtered.forEach((r) => next.delete(r.id));
    else filtered.forEach((r) => next.add(r.id));
    setSelectedIds(next);
  };

  const toggleOne = (id: string) => {
    const next = new Set(selectedIds);
    if (next.has(id)) next.delete(id);
    else next.add(id);
    setSelectedIds(next);
  };

  return (
    <Modal title={title} icon={<FileText size={22} />} wide onClose={onClose}>
      <div className="input-wrap" style={{ marginBottom: 14 }}>
        <span className="input-icon">
          <Search size={18} />
        </span>
        <input
          type="text"
          className="bl-input with-icon"
          placeholder="Search records, biomarkers or labs..."
          value={query}
          onChange={(e) => setQuery(e.target.value)}
        />
      </div>

      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 10,
          flexWrap: 'wrap',
          marginBottom: 16,
        }}
      >
        <div className="chip-row">
          {(['All Reports', 'Needs Attention', 'Lab Delivered'] as const).map((f) => (
            <button
              key={f}
              type="button"
              className={`chip ${filter === f ? 'active' : ''}`}
              onClick={() => setFilter(f)}
            >
              {f}
            </button>
          ))}
        </div>
        <button type="button" className="btn btn-sm btn-outline" onClick={toggleAll}>
          {allSelected ? 'Deselect All' : 'Select All'}
        </button>
      </div>

      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 10 }}>
        <span style={{ fontSize: 14, fontWeight: 800 }}>Available Reports ({filtered.length})</span>
        <span className="pill pill-mint">{selectedIds.size} selected</span>
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: 10, maxHeight: 340, overflowY: 'auto', paddingRight: 4 }}>
        {filtered.length === 0 ? (
          <div className="bl-card" style={{ textAlign: 'center', color: 'var(--bl-text-muted)' }}>
            No medical reports match your filter.
          </div>
        ) : (
          filtered.map((r) => {
            const isSel = selectedIds.has(r.id);
            const isAbn = r.abnormalCount > 0;
            return (
              <button
                key={r.id}
                type="button"
                onClick={() => toggleOne(r.id)}
                className="bl-card bl-card-clickable"
                style={{
                  textAlign: 'left',
                  padding: '14px 16px',
                  display: 'flex',
                  alignItems: 'center',
                  gap: 14,
                  borderColor: isSel ? 'var(--bl-forest)' : 'var(--bl-border)',
                  background: isSel ? 'var(--bl-surface-selected)' : '#fff',
                }}
              >
                <div
                  style={{
                    width: 24,
                    height: 24,
                    borderRadius: '50%',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    flexShrink: 0,
                    background: isSel ? 'var(--bl-forest)' : '#fff',
                    border: `2px solid ${isSel ? 'var(--bl-forest)' : 'var(--bl-border)'}`,
                    color: '#fff',
                  }}
                >
                  {isSel && <Check size={14} />}
                </div>
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div
                    style={{
                      fontSize: 14.5,
                      fontWeight: 800,
                      color: isSel ? 'var(--bl-forest)' : 'var(--bl-text)',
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
                <span className={`pill ${isAbn ? 'pill-warning' : 'pill-mint'}`}>
                  {isAbn ? `${r.abnormalCount} Review` : 'Optimal'}
                </span>
              </button>
            );
          })
        )}
      </div>

      <div
        style={{
          display: 'flex',
          justifyContent: 'flex-end',
          gap: 10,
          marginTop: 18,
          paddingTop: 14,
          borderTop: '1px solid var(--bl-border-light)',
        }}
      >
        <button type="button" className="btn btn-outline" onClick={onClose}>
          Cancel
        </button>
        <button
          type="button"
          className="btn btn-primary"
          disabled={selectedIds.size === 0}
          onClick={() => {
            const chosen = state.reports.filter((r) => selectedIds.has(r.id));
            onConfirm(chosen);
          }}
        >
          <Check size={16} /> Apply Selection ({selectedIds.size})
        </button>
      </div>
    </Modal>
  );
};
