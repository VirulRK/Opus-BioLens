import React, { useMemo, useState } from 'react';
import { Activity, Check, CheckCircle2, Plus, TrendingUp, X } from 'lucide-react';
import { BiomarkerRangeBar } from '../charts/BiomarkerRangeBar';
import { Modal } from '../common/Modal';
import { useBioLens } from '../../context/BioLensContext';
import { CLINICAL_CATEGORIES } from '../../data/mockData';
import { collectBiomarkerCatalog } from '../../pages/HomePage';
import type { BiomarkerData } from '../../types/biolens';

export const AllBiomarkersModal: React.FC<{ onClose: () => void }> = ({ onClose }) => {
  const { state, toggleHomeBiomarkerPinned } = useBioLens();
  const reportsWithBio = state.reports.filter((r) => r.biomarkers.length > 0);

  return (
    <Modal title="All Biomarkers" icon={<Activity size={22} />} wide onClose={onClose}>
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 16 }}>
        <span style={{ fontSize: 13.5, color: 'var(--bl-text-secondary)' }}>
          Grouped by laboratory report — pin markers to your Home dashboard
        </span>
        <span className="pill pill-mint">{state.homePinnedBiomarkers.length} on Home</span>
      </div>

      {reportsWithBio.map((r) => (
        <div key={r.id} className="bl-card-tinted" style={{ marginBottom: 18, padding: 18 }}>
          <div
            style={{
              display: 'flex',
              alignItems: 'flex-start',
              justifyContent: 'space-between',
              gap: 10,
              marginBottom: 14,
            }}
          >
            <div>
              <div style={{ fontSize: 16, fontWeight: 900 }}>{r.title}</div>
              <div style={{ fontSize: 12.5, color: 'var(--bl-text-secondary)', fontWeight: 600, marginTop: 2 }}>
                {r.labName} • {r.date}
              </div>
            </div>
            <span className="pill pill-mint">{r.biomarkers.length} markers</span>
          </div>

          <div className="bento-grid-2">
            {r.biomarkers.map((b) => {
              const isPinned = state.homePinnedBiomarkers.includes(b.name);
              const isHigh = Boolean(b.isHigh) || b.value > b.refMax;
              return (
                <div
                  key={b.name}
                  className="bl-card"
                  style={{
                    padding: 14,
                    borderColor: isPinned ? 'var(--bl-forest)' : 'var(--bl-border)',
                    display: 'flex',
                    flexDirection: 'column',
                    justifyContent: 'space-between',
                    gap: 10,
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8 }}>
                    <span style={{ fontSize: 13.5, fontWeight: 800 }}>{b.name}</span>
                    <button
                      type="button"
                      className={`btn btn-sm ${isPinned ? 'btn-mint' : 'btn-outline'}`}
                      style={{ padding: '4px 9px', fontSize: 11.5 }}
                      onClick={() => toggleHomeBiomarkerPinned(b.name)}
                    >
                      {isPinned ? '✓ On Home' : '+ Pin'}
                    </button>
                  </div>

                  <div>
                    <span
                      style={{
                        fontSize: 21,
                        fontWeight: 900,
                        color: isHigh ? 'var(--bl-danger)' : 'var(--bl-text)',
                      }}
                    >
                      {b.value}
                    </span>{' '}
                    <span style={{ fontSize: 12, color: 'var(--bl-text-muted)' }}>{b.unit}</span>
                    <div style={{ fontSize: 11, color: 'var(--bl-text-muted)' }}>
                      Ref: {b.refIntervalText}
                    </div>
                  </div>

                  <BiomarkerRangeBar biomarker={b} />
                </div>
              );
            })}
          </div>
        </div>
      ))}
    </Modal>
  );
};

export const GoalSettingModal: React.FC<{ onClose: () => void }> = ({ onClose }) => {
  const { state, addOrUpdateGoal, showToast } = useBioLens();

  const catalog = useMemo(() => {
    const map = collectBiomarkerCatalog(state.reports);
    if (!map['Fasting Blood Glucose']) {
      map['Fasting Blood Glucose'] = {
        name: 'Fasting Blood Glucose',
        value: 115,
        unit: 'mg/dL',
        refMin: 70,
        refMax: 99,
        refIntervalText: '70–99',
        isHigh: true,
      };
    }
    return map;
  }, [state.reports]);

  const defaultBio = state.goals[0]?.biomarkerName || 'Fasting Blood Glucose';
  const [selected, setSelected] = useState<Set<string>>(() => new Set([defaultBio]));
  const [strategy, setStrategy] = useState<0 | 1>(0);
  const [showAll, setShowAll] = useState(false);
  const [customTargetVal, setCustomTargetVal] = useState(
    String(Math.round(state.goals[0]?.targetValue ?? 99))
  );
  const [targetDate, setTargetDate] = useState('2026-12-15');

  const suggested = Object.values(catalog).slice(0, 4);

  const toggleBio = (name: string) => {
    setSelected((prev) => {
      const next = new Set(prev);
      if (next.has(name)) {
        if (next.size > 1) next.delete(name);
      } else {
        next.add(name);
      }
      return next;
    });
  };

  const renderPickCard = (b: BiomarkerData) => {
    const isSel = selected.has(b.name);
    return (
      <button
        key={b.name}
        type="button"
        className="bl-card"
        style={{
          textAlign: 'left',
          padding: 12,
          borderColor: isSel ? 'var(--bl-forest)' : 'var(--bl-border)',
          background: isSel ? 'var(--bl-mint)' : 'var(--bl-surface-soft)',
        }}
        onClick={() => toggleBio(b.name)}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 6, marginBottom: 6 }}>
          <span style={{ color: isSel ? 'var(--bl-forest)' : 'var(--bl-text-muted)', display: 'flex' }}>
            {isSel ? <CheckCircle2 size={16} /> : <Plus size={16} />}
          </span>
          <span style={{ fontSize: 13, fontWeight: 800, color: isSel ? 'var(--bl-forest)' : 'var(--bl-text)' }}>
            {b.name}
          </span>
        </div>
        <div
          style={{
            fontSize: 18,
            fontWeight: 900,
            color: b.isHigh ? 'var(--bl-danger)' : 'var(--bl-text)',
            marginBottom: 6,
          }}
        >
          {b.value}{' '}
          <span style={{ fontSize: 11.5, fontWeight: 600, color: 'var(--bl-text-muted)' }}>{b.unit}</span>
        </div>
        <BiomarkerRangeBar biomarker={b} />
      </button>
    );
  };

  const handleSave = () => {
    const dt = new Date(`${targetDate}T00:00:00`);
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const formattedDate = Number.isNaN(dt.getTime())
      ? targetDate
      : `${dt.getDate()} ${months[dt.getMonth()]} ${dt.getFullYear()}`;
    const parsedCustom = parseFloat(customTargetVal);

    selected.forEach((name) => {
      const bio = catalog[name] || {
        name,
        value: 110,
        unit: 'mg/dL',
        refMin: 70,
        refMax: 99,
        refIntervalText: '70–99',
      };
      const targetVal = strategy === 1 && !Number.isNaN(parsedCustom) ? parsedCustom : bio.refMax;
      addOrUpdateGoal({
        biomarkerName: bio.name,
        startValue: +(bio.value * 1.1).toFixed(1),
        currentValue: bio.value,
        targetValue: targetVal,
        targetDate: formattedDate,
        unit: bio.unit,
      });
    });

    onClose();
    showToast('Health Goals Updated', `Tracking ${selected.size} biomarker target(s) for ${formattedDate}.`);
  };

  return (
    <Modal title="Set Health Target" icon={<TrendingUp size={22} />} wide onClose={onClose}>
      <p style={{ margin: '0 0 16px', fontSize: 13.5, color: 'var(--bl-text-secondary)' }}>
        Select one or multiple biomarker widgets to track towards target clinical ranges.
      </p>

      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 10 }}>
        <span style={{ fontSize: 15, fontWeight: 900 }}>
          {showAll ? 'All Laboratory Biomarkers' : 'Suggested Biomarkers'}
        </span>
        <button
          type="button"
          className={`btn btn-sm ${showAll ? 'btn-primary' : 'btn-mint'}`}
          onClick={() => setShowAll((v) => !v)}
        >
          {showAll ? 'Show Suggested' : 'Select from All'}
        </button>
      </div>

      {!showAll ? (
        <div className="bento-grid-2" style={{ marginBottom: 20 }}>
          {suggested.map(renderPickCard)}
        </div>
      ) : (
        <div style={{ maxHeight: 250, overflowY: 'auto', marginBottom: 20, paddingRight: 4 }}>
          {state.reports
            .filter((r) => r.biomarkers.length > 0)
            .map((r) => (
              <div key={r.id} style={{ marginBottom: 12 }}>
                <div style={{ fontSize: 12.5, fontWeight: 800, color: 'var(--bl-forest)', marginBottom: 8 }}>
                  {r.title} ({r.date})
                </div>
                <div className="bento-grid-2">{r.biomarkers.map(renderPickCard)}</div>
              </div>
            ))}
        </div>
      )}

      <div style={{ fontSize: 15, fontWeight: 900, marginBottom: 10 }}>Goal Strategy</div>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 10, marginBottom: 18 }}>
        <button
          type="button"
          className="bl-card"
          style={{
            textAlign: 'left',
            padding: 15,
            borderColor: strategy === 0 ? 'var(--bl-forest)' : 'var(--bl-border)',
            background: strategy === 0 ? 'var(--bl-mint)' : '#fff',
          }}
          onClick={() => setStrategy(0)}
        >
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
            <strong style={{ fontSize: 14.5 }}>Auto-Suggested Reference Range</strong>
            <span className="pill pill-forest">Standard</span>
          </div>
          <div style={{ fontSize: 12.5, color: 'var(--bl-text-secondary)', marginTop: 4 }}>
            Calibrates goals to stay within clinical upper and lower reference boundaries.
          </div>
        </button>

        <div
          className="bl-card"
          style={{
            padding: 15,
            cursor: 'pointer',
            borderColor: strategy === 1 ? 'var(--bl-forest)' : 'var(--bl-border)',
            background: strategy === 1 ? 'var(--bl-mint)' : '#fff',
          }}
          onClick={() => setStrategy(1)}
        >
          <strong style={{ fontSize: 14.5 }}>Custom Doctor-Advised Target</strong>
          <div style={{ fontSize: 12.5, color: 'var(--bl-text-secondary)', marginTop: 4 }}>
            Enter personalized numerical target and target date advised by your physician.
          </div>
          {strategy === 1 && (
            <div style={{ marginTop: 12 }} onClick={(e) => e.stopPropagation()}>
              <label className="field-label" style={{ display: 'block', marginBottom: 4 }}>
                Target Numerical Value
              </label>
              <input
                type="number"
                className="bl-input"
                value={customTargetVal}
                placeholder="e.g. 95"
                onChange={(e) => setCustomTargetVal(e.target.value)}
              />
            </div>
          )}
        </div>
      </div>

      <div className="field-group">
        <label className="field-label">Target Date</label>
        <input
          type="date"
          className="bl-input"
          value={targetDate}
          min="2026-01-01"
          max="2035-12-31"
          onChange={(e) => setTargetDate(e.target.value)}
        />
      </div>

      <button type="button" className="btn btn-primary btn-lg btn-block" onClick={handleSave}>
        Save {selected.size} Health {selected.size > 1 ? 'Goals' : 'Goal'}
      </button>
    </Modal>
  );
};

export const TrajectoryModal: React.FC<{ onClose: () => void }> = ({ onClose }) => {
  const {
    state,
    setPinnedTrajectoryBiomarker,
    addTrajectoryBiomarker,
    removeTrajectoryBiomarker,
    getTrajectoryReportsFor,
    setTrajectoryReportsFor,
  } = useBioLens();

  const [selectedCategory, setSelectedCategory] = useState('Lipid Profile');
  const currentReports = getTrajectoryReportsFor(state.selectedPinnedBiomarker);

  return (
    <Modal title="Biomarker Trajectory" icon={<TrendingUp size={22} />} wide onClose={onClose}>
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 10 }}>
        <strong style={{ fontSize: 15 }}>Active Graphs</strong>
        <span className="pill pill-mint">{state.trajectoryBiomarkers.length} tracked</span>
      </div>

      <div className="chip-row" style={{ marginBottom: 20 }}>
        {state.trajectoryBiomarkers.map((name) => {
          const isSel = state.selectedPinnedBiomarker === name;
          return (
            <div key={name} className={`chip ${isSel ? 'active' : ''}`} style={{ padding: '6px 12px' }}>
              <button
                type="button"
                style={{ fontWeight: 'inherit' }}
                onClick={() => setPinnedTrajectoryBiomarker(name)}
              >
                {name}
              </button>
              {state.trajectoryBiomarkers.length > 1 && (
                <button
                  type="button"
                  style={{ display: 'flex', opacity: 0.8 }}
                  aria-label={`Remove ${name}`}
                  onClick={() => removeTrajectoryBiomarker(name)}
                >
                  <X size={14} />
                </button>
              )}
            </div>
          );
        })}
      </div>

      <div style={{ fontSize: 15, fontWeight: 800, marginBottom: 10 }}>Suggested Clinical Categories</div>
      <div className="chip-row" style={{ marginBottom: 12 }}>
        {Object.keys(CLINICAL_CATEGORIES).map((cat) => (
          <button
            key={cat}
            type="button"
            className={`chip ${selectedCategory === cat ? 'active' : ''}`}
            onClick={() => setSelectedCategory(cat)}
          >
            {cat}
          </button>
        ))}
      </div>

      <div className="bl-card-tinted" style={{ padding: 14, marginBottom: 20 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 10, fontSize: 12.5 }}>
          <strong style={{ color: 'var(--bl-text-secondary)' }}>{selectedCategory} Biomarkers</strong>
          <span style={{ color: 'var(--bl-forest)', fontWeight: 700 }}>Tap to add / pin</span>
        </div>
        <div className="chip-row">
          {(CLINICAL_CATEGORIES[selectedCategory] || []).map((bName) => {
            const isTracked = state.trajectoryBiomarkers.includes(bName);
            const isPinned = state.selectedPinnedBiomarker === bName;
            return (
              <button
                key={bName}
                type="button"
                className={`chip ${isPinned ? 'active' : ''}`}
                style={{
                  padding: '6px 12px',
                  fontSize: 12.5,
                  ...(!isPinned && isTracked
                    ? { background: 'var(--bl-mint)', borderColor: 'var(--bl-forest)', color: 'var(--bl-forest)' }
                    : {}),
                }}
                onClick={() => addTrajectoryBiomarker(bName)}
              >
                {isPinned || isTracked ? <Check size={13} /> : <Plus size={13} />}
                <span>{bName}</span>
              </button>
            );
          })}
        </div>
      </div>

      <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 10 }}>
        <strong style={{ fontSize: 15 }}>Reports for {state.selectedPinnedBiomarker}</strong>
        <span style={{ fontSize: 12.5, color: 'var(--bl-text-secondary)' }}>
          {currentReports.length} of {state.reports.length} reports
        </span>
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: 8, maxHeight: 220, overflowY: 'auto' }}>
        {state.reports.map((r) => {
          const isSel = currentReports.includes(r.id);
          return (
            <button
              key={r.id}
              type="button"
              className="bl-card"
              style={{
                textAlign: 'left',
                padding: '11px 14px',
                display: 'flex',
                alignItems: 'center',
                gap: 12,
                borderColor: isSel ? 'var(--bl-forest)' : 'var(--bl-border)',
                background: isSel ? 'var(--bl-surface-tinted)' : '#fff',
              }}
              onClick={() => {
                const updated = [...currentReports];
                const idx = updated.indexOf(r.id);
                if (idx !== -1) {
                  if (updated.length > 1) updated.splice(idx, 1);
                } else {
                  updated.push(r.id);
                }
                setTrajectoryReportsFor(state.selectedPinnedBiomarker, updated);
              }}
            >
              <span style={{ color: isSel ? 'var(--bl-forest)' : 'var(--bl-text-muted)', display: 'flex' }}>
                {isSel ? <CheckCircle2 size={18} /> : <Plus size={18} />}
              </span>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div
                  style={{
                    fontSize: 13.5,
                    fontWeight: 800,
                    color: isSel ? 'var(--bl-forest)' : 'var(--bl-text)',
                  }}
                >
                  {r.title}
                </div>
                <div style={{ fontSize: 12, color: 'var(--bl-text-secondary)' }}>
                  {r.date} • {r.labName}
                </div>
              </div>
            </button>
          );
        })}
      </div>
    </Modal>
  );
};
