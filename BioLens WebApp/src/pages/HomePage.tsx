import React, { useMemo, useState } from 'react';
import { ArrowLeft, ArrowRight, Lightbulb, Plus, ShieldCheck, Sparkles, X } from 'lucide-react';
import { BiomarkerRangeBar } from '../components/charts/BiomarkerRangeBar';
import { TrendLineChart } from '../components/charts/TrendLineChart';
import { useBioLens } from '../context/BioLensContext';
import type { BiomarkerData, LabReportModel } from '../types/biolens';

export function collectBiomarkerCatalog(reports: LabReportModel[]): Record<string, BiomarkerData> {
  const map: Record<string, BiomarkerData> = {};
  reports.forEach((r) => {
    r.biomarkers.forEach((b) => {
      if (!map[b.name]) map[b.name] = b;
    });
  });
  const fallbacks: BiomarkerData[] = [
    { name: 'Fasting Glucose', value: 115, unit: 'mg/dL', refMin: 70, refMax: 99, refIntervalText: '70–99', isHigh: true },
    { name: '25-OH Vitamin D', value: 34, unit: 'ng/mL', refMin: 30, refMax: 100, refIntervalText: '30–100' },
    { name: 'LDL Cholesterol', value: 142, unit: 'mg/dL', refMin: 0, refMax: 129, refIntervalText: '0–129', isHigh: true },
    { name: 'Hemoglobin (Hb)', value: 14.8, unit: 'g/dL', refMin: 13.5, refMax: 17.5, refIntervalText: '13.5–17.5' },
  ];
  fallbacks.forEach((f) => {
    if (!map[f.name]) map[f.name] = f;
  });
  return map;
}

export const HomePage: React.FC = () => {
  const {
    state,
    currentUser,
    switchedProfile,
    isViewOnlyMode,
    setScreen,
    setPinnedTrajectoryBiomarker,
    removeGoal,
    setActiveModal,
    showToast,
  } = useBioLens();

  const [summaryIdx, setSummaryIdx] = useState(0);

  const hour = new Date().getHours();
  const greeting = hour < 12 ? 'Good morning,' : hour < 17 ? 'Good afternoon,' : 'Good evening,';

  const summaryCards = useMemo(() => {
    const r = state.reports;
    return [
      r[0] && {
        tag: 'METABOLIC & LIPID SUMMARY',
        headline: 'Your metabolic markers show an upward trend in Fasting Glucose since your last lab visit.',
        tip: 'Replace white rice with red nadu rice and reduce thick coconut milk.',
        report: r[0],
      },
      r[1] && {
        tag: 'GLYCEMIC & BLOOD COUNT',
        headline: 'Fasting glucose measured at 108 mg/dL; red blood cell & hemoglobin vitality are strong.',
        tip: 'Incorporate cinnamon tea and 15-minute walks after morning meals.',
        report: r[1],
      },
      r[2] && {
        tag: 'CARDIOVASCULAR HEALTH',
        headline: 'hs-CRP level is 1.1 mg/L, indicating low systemic inflammation and strong cardiac protection.',
        tip: 'Maintain dietary omega-3s with roasted flaxseeds and fresh leafy greens.',
        report: r[2],
      },
      r[3] && {
        tag: 'THYROID & HEPATIC PANEL',
        headline: 'Thyroid-stimulating hormone (2.1 uIU/mL) and liver enzyme clearance are in perfect balance.',
        tip: 'Ensure adequate dietary iodine from seafood and maintain hydration.',
        report: r[3],
      },
    ].filter(Boolean) as Array<{ tag: string; headline: string; tip: string; report: LabReportModel }>;
  }, [state.reports]);

  const safeIdx = summaryIdx >= summaryCards.length ? 0 : summaryIdx;
  const activeCard = summaryCards[safeIdx];

  const pinnedCards = useMemo(() => {
    const catalog = collectBiomarkerCatalog(state.reports);
    return state.homePinnedBiomarkers.map((name) => {
      const key = Object.keys(catalog).find(
        (k) => k.toLowerCase().includes(name.toLowerCase()) || name.toLowerCase().includes(k.toLowerCase())
      );
      return key
        ? catalog[key]
        : { name, value: 115, unit: 'mg/dL', refMin: 70, refMax: 99, refIntervalText: '70–99' };
    });
  }, [state.homePinnedBiomarkers, state.reports]);

  return (
    <div className="page-container">
      <div className="home-greeting-bar">
        <div>
          <div className="header-greeting">{switchedProfile ? 'Managing Profile' : greeting}</div>
          <div className="header-name">{switchedProfile ? switchedProfile.name : currentUser.fullName}</div>
        </div>
        <span className="pill pill-mint" style={{ padding: '7px 14px' }}>
          <ShieldCheck size={15} /> Sri Lanka PDPA • PII Stripped
        </span>
      </div>

      {/* 1. AI Health Summary Carousel */}
      {activeCard && (
        <section style={{ marginBottom: 28 }}>
          <div className="ai-hero-card">
            <div
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                gap: 12,
                marginBottom: 14,
              }}
            >
              <div
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  gap: 8,
                  fontSize: 12,
                  fontWeight: 800,
                  letterSpacing: 0.8,
                  opacity: 0.92,
                }}
              >
                <Sparkles size={16} />
                <span>{activeCard.tag}</span>
              </div>

              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <button
                  type="button"
                  className="icon-btn"
                  aria-label="Previous insight"
                  style={{
                    width: 34,
                    height: 34,
                    background: 'rgba(255,255,255,0.16)',
                    borderColor: 'rgba(255,255,255,0.28)',
                    color: '#fff',
                  }}
                  onClick={() => setSummaryIdx((safeIdx - 1 + summaryCards.length) % summaryCards.length)}
                >
                  <ArrowLeft size={16} />
                </button>
                <button
                  type="button"
                  className="icon-btn"
                  aria-label="Next insight"
                  style={{
                    width: 34,
                    height: 34,
                    background: 'rgba(255,255,255,0.16)',
                    borderColor: 'rgba(255,255,255,0.28)',
                    color: '#fff',
                  }}
                  onClick={() => setSummaryIdx((safeIdx + 1) % summaryCards.length)}
                >
                  <ArrowRight size={16} />
                </button>
                <button
                  type="button"
                  className="btn btn-sm"
                  style={{ background: '#fff', color: 'var(--bl-forest)', borderRadius: 999, padding: '7px 14px' }}
                  onClick={() => setScreen('reportDetail', { selectedReportId: activeCard.report.id })}
                >
                  View Report <ArrowRight size={14} />
                </button>
              </div>
            </div>

            <h2
              style={{
                margin: '0 0 16px',
                fontSize: 21,
                fontWeight: 900,
                lineHeight: 1.35,
                letterSpacing: -0.3,
                maxWidth: 780,
              }}
            >
              {activeCard.headline}
            </h2>

            <div className="ai-action-box">
              <span style={{ display: 'flex', flexShrink: 0 }}>
                <Lightbulb size={18} />
              </span>
              <span>
                <strong>Action Plan:</strong> {activeCard.tip}
              </span>
            </div>

            <div className="carousel-dots">
              {summaryCards.map((_, i) => (
                <button
                  key={i}
                  type="button"
                  className={`carousel-dot ${i === safeIdx ? 'active' : ''}`}
                  aria-label={`Summary card ${i + 1}`}
                  onClick={() => setSummaryIdx(i)}
                />
              ))}
            </div>
          </div>
        </section>
      )}

      {/* 2. Key Biomarkers Grid */}
      <section style={{ marginBottom: 30 }}>
        <div className="section-header">
          <h3 className="section-title">Key Biomarkers</h3>
          <button
            type="button"
            className="section-link"
            onClick={() => setActiveModal({ type: 'allBiomarkers' })}
          >
            See All
          </button>
        </div>

        <div className="bento-grid-4">
          {pinnedCards.map((b) => {
            const isHigh = Boolean(b.isHigh) || b.value > b.refMax;
            const valStr = b.value % 1 === 0 ? String(Math.round(b.value)) : String(b.value);
            return (
              <div
                key={b.name}
                className={isHigh ? 'bl-card-danger' : 'bl-card-tinted'}
                style={{ display: 'flex', flexDirection: 'column', justifyContent: 'space-between', gap: 12 }}
              >
                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8 }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 7, minWidth: 0 }}>
                    <span
                      style={{
                        width: 9,
                        height: 9,
                        borderRadius: 3,
                        background: isHigh ? 'var(--bl-danger)' : 'var(--bl-forest)',
                        flexShrink: 0,
                      }}
                    />
                    <span style={{ fontSize: 13.5, fontWeight: 800, lineHeight: 1.25 }}>{b.name}</span>
                  </div>
                  <span
                    className={`pill ${isHigh ? 'pill-danger' : 'pill-mint'}`}
                    style={{ fontSize: 11, padding: '3px 8px', flexShrink: 0 }}
                  >
                    {isHigh ? 'High' : 'Optimal'}
                  </span>
                </div>

                <div>
                  <div style={{ display: 'flex', alignItems: 'baseline', gap: 5 }}>
                    <span
                      style={{
                        fontSize: 26,
                        fontWeight: 900,
                        letterSpacing: -0.6,
                        color: isHigh ? 'var(--bl-danger)' : 'var(--bl-text)',
                      }}
                    >
                      {valStr}
                    </span>
                    <span style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--bl-text-muted)' }}>
                      {b.unit}
                    </span>
                  </div>
                  <div style={{ fontSize: 11.5, color: 'var(--bl-text-muted)', marginTop: 2 }}>
                    Ref: {b.refIntervalText}
                  </div>
                </div>

                <BiomarkerRangeBar biomarker={b} />
              </div>
            );
          })}
        </div>
      </section>

      {/* 3 & 4. Biomarker Trajectory & Health Goals */}
      <div className="split-layout">
        <section>
          <div className="section-header">
            <h3 className="section-title">Biomarker Trajectory</h3>
            <button
              type="button"
              className="section-link"
              onClick={() => setActiveModal({ type: 'trajectory' })}
            >
              See All
            </button>
          </div>

          <div className="chip-row" style={{ marginBottom: 14 }}>
            {state.trajectoryBiomarkers.map((name) => (
              <button
                key={name}
                type="button"
                className={`chip ${state.selectedPinnedBiomarker === name ? 'active' : ''}`}
                onClick={() => setPinnedTrajectoryBiomarker(name)}
              >
                {name}
              </button>
            ))}
          </div>

          <div className="bl-card-tinted" style={{ padding: 14 }}>
            <TrendLineChart biomarkerName={state.selectedPinnedBiomarker} />
          </div>
        </section>

        <section>
          <div className="section-header">
            <h3 className="section-title">Health Goals</h3>
            <button
              type="button"
              className="btn btn-sm btn-mint"
              onClick={() => {
                if (isViewOnlyMode) {
                  showToast('View-Only Mode', 'Setting goals is restricted in View-Only caregiver mode.', 'warning');
                } else {
                  setActiveModal({ type: 'goalSetting' });
                }
              }}
            >
              <Plus size={15} /> Set Goal
            </button>
          </div>

          <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
            {state.goals.length === 0 ? (
              <div className="bl-card" style={{ textAlign: 'center', color: 'var(--bl-text-muted)', fontSize: 14 }}>
                No active health goals yet. Click <strong>Set Goal</strong> to start tracking.
              </div>
            ) : (
              state.goals.map((g) => {
                const totalDelta = Math.abs(g.startValue - g.targetValue);
                const achieved =
                  totalDelta === 0 ? 1 : Math.min(1, Math.max(0, Math.abs(g.startValue - g.currentValue) / totalDelta));
                const pct = Math.round(achieved * 100);
                return (
                  <div key={g.biomarkerName} className="bl-card-tinted" style={{ padding: 18 }}>
                    <div
                      style={{
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'space-between',
                        gap: 10,
                        marginBottom: 10,
                      }}
                    >
                      <span style={{ fontSize: 16, fontWeight: 900 }}>{g.biomarkerName}</span>
                      <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                        <span className="pill pill-mint">{pct}% achieved</span>
                        <button
                          type="button"
                          className="icon-btn"
                          style={{ width: 28, height: 28 }}
                          title="Remove goal"
                          onClick={() => {
                            if (isViewOnlyMode) {
                              showToast(
                                'View-Only Mode',
                                'Modifying goals is restricted in View-Only caregiver mode.',
                                'warning'
                              );
                            } else {
                              removeGoal(g.biomarkerName);
                            }
                          }}
                        >
                          <X size={13} />
                        </button>
                      </div>
                    </div>
                    <div className="progress-track" style={{ marginBottom: 12 }}>
                      <div className="progress-fill" style={{ width: `${pct}%` }} />
                    </div>
                    <div style={{ display: 'flex', justifyContent: 'space-between', gap: 8, fontSize: 13 }}>
                      <span style={{ color: 'var(--bl-text-secondary)', fontWeight: 600 }}>
                        Current: {Math.round(g.currentValue)} {g.unit}
                      </span>
                      <span style={{ color: 'var(--bl-forest)', fontWeight: 800 }}>
                        Target: {Math.round(g.targetValue)} {g.unit} ({g.targetDate})
                      </span>
                    </div>
                  </div>
                );
              })
            )}
          </div>
        </section>
      </div>
    </div>
  );
};
