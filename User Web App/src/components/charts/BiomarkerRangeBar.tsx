import React from 'react';
import type { BiomarkerData } from '../../types/biolens';

interface BiomarkerRangeBarProps {
  biomarker: BiomarkerData;
}

export const BiomarkerRangeBar: React.FC<BiomarkerRangeBarProps> = ({ biomarker }) => {
  const refMin = biomarker.refMin;
  const refMax = biomarker.refMax <= biomarker.refMin ? biomarker.refMin + 1 : biomarker.refMax;
  const refSpan = refMax - refMin;
  const lowerBuffer = refMin > 0 ? refSpan * 0.6 : 0;
  const displayMin = Math.max(0, refMin - lowerBuffer);
  const higherBuffer = refSpan * 0.8;
  const candidateMax = refMax + higherBuffer;
  const displayMax = biomarker.value > candidateMax ? biomarker.value * 1.15 : candidateMax;
  const totalRange = displayMax - displayMin > 0 ? displayMax - displayMin : 1;

  const healthyStartPct = Math.max(0, Math.min(100, ((refMin - displayMin) / totalRange) * 100));
  const healthyEndPct = Math.max(0, Math.min(100, ((refMax - displayMin) / totalRange) * 100));
  const healthyWidthPct = Math.max(5, healthyEndPct - healthyStartPct);
  const rightDangerPct = Math.max(0, 100 - (healthyStartPct + healthyWidthPct));
  const currentPct = Math.max(3, Math.min(97, ((biomarker.value - displayMin) / totalRange) * 100));

  const isAbnormal =
    Boolean(biomarker.isHigh) ||
    Boolean(biomarker.isLow) ||
    biomarker.value < refMin ||
    biomarker.value > refMax;

  return (
    <div
      className="range-bar-wrap"
      title={`Value: ${biomarker.value} ${biomarker.unit} (Ref: ${biomarker.refIntervalText})`}
    >
      <div className="range-bar-track">
        {healthyStartPct > 1 && (
          <div className="range-zone-danger" style={{ width: `${healthyStartPct.toFixed(1)}%` }} />
        )}
        <div className="range-zone-healthy" style={{ width: `${healthyWidthPct.toFixed(1)}%` }} />
        {rightDangerPct > 1 && (
          <div className="range-zone-danger" style={{ width: `${rightDangerPct.toFixed(1)}%` }} />
        )}
      </div>
      <div
        className={`range-dot ${isAbnormal ? 'abnormal' : 'normal'}`}
        style={{ left: `${currentPct.toFixed(1)}%` }}
      />
    </div>
  );
};
