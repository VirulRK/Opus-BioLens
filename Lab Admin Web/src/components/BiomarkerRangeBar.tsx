import React from 'react';
import type { LabBiomarker } from '../types/lab';
import { computeRangeBarGeometry } from '../utils/labMetrics';

interface BiomarkerRangeBarProps {
  biomarker: LabBiomarker;
  editable?: boolean;
  onValueChange?: (nextNumeric: number | null, nextRaw: string) => void;
}

/**
 * Dynamic visual Biomarker Card (Sprint 1 S1.2): renders test name, value, unit,
 * High/Normal/Low badge, and a colored Red-Green-Red clinical range track directly
 * from real `biomarkers[]` JSON returned by `ocr-pii-service`.
 */
export const BiomarkerRangeBar: React.FC<BiomarkerRangeBarProps> = ({
  biomarker,
  editable = false,
  onValueChange,
}) => {
  const geom = computeRangeBarGeometry(biomarker);
  const unit = biomarker.canonical_unit || biomarker.unit || '';
  const displayValue =
    biomarker.canonical_value !== undefined && biomarker.canonical_value !== null
      ? String(biomarker.canonical_value)
      : biomarker.value_numeric !== null
        ? String(biomarker.value_numeric)
        : biomarker.value_raw;

  const refText =
    biomarker.reference_range ||
    (biomarker.ref_min != null && biomarker.ref_max != null
      ? `${biomarker.ref_min} - ${biomarker.ref_max}`
      : '—');

  const badgeStyles =
    geom.resolvedStatus === 'high' || geom.resolvedStatus === 'low' || geom.isAbnormal
      ? 'bg-red-50 text-red-700 border-red-200'
      : geom.resolvedStatus === 'normal'
        ? 'bg-emerald-50 text-emerald-800 border-emerald-200'
        : 'bg-gray-100 text-gray-600 border-gray-200';

  const badgeLabel =
    geom.resolvedStatus === 'high'
      ? 'HIGH'
      : geom.resolvedStatus === 'low'
        ? 'LOW'
        : geom.resolvedStatus === 'normal'
          ? 'NORMAL'
          : 'REVIEW';

  return (
    <div
      className={`rounded-2xl border p-4 transition-colors ${
        geom.isAbnormal
          ? 'border-red-200 bg-red-50/30'
          : 'border-emerald-100 bg-white hover:border-emerald-200'
      }`}
    >
      <div className="flex items-start justify-between gap-3">
        <div className="min-w-0">
          <p className="truncate text-sm font-bold text-gray-900">{biomarker.name}</p>
          <p className="mt-0.5 text-xs text-gray-500">
            Ref: {refText} {unit}
            {biomarker.loinc_code ? ` · LOINC ${biomarker.loinc_code}` : ''}
          </p>
        </div>

        <span
          className={`shrink-0 rounded-lg border px-2 py-0.5 text-[11px] font-bold tracking-wide ${badgeStyles}`}
        >
          {badgeLabel}
        </span>
      </div>

      <div className="mt-3 flex items-baseline justify-between gap-2">
        {editable && onValueChange ? (
          <div className="flex items-center gap-1.5">
            <input
              type="number"
              step="any"
              aria-label={`Value for ${biomarker.name}`}
              value={biomarker.value_raw || displayValue}
              onChange={(e) => {
                const raw = e.target.value;
                const parsed = raw.trim() === '' ? null : Number(raw);
                onValueChange(Number.isFinite(parsed) ? parsed : null, raw);
              }}
              className="w-24 rounded-lg border border-gray-300 bg-white px-2.5 py-1 text-right text-base font-bold text-gray-900 focus:border-forest focus:outline-none"
            />
            <span className="text-xs font-semibold text-gray-500">{unit}</span>
          </div>
        ) : (
          <p
            className={`text-xl font-extrabold ${
              geom.isAbnormal ? 'text-red-600' : 'text-forest'
            }`}
          >
            {displayValue}{' '}
            <span className="text-xs font-semibold text-gray-500">{unit}</span>
          </p>
        )}
        {biomarker.canonical_key && (
          <span className="font-mono text-[11px] text-gray-400">{biomarker.canonical_key}</span>
        )}
      </div>

      {/* Visual Red / Green / Red Clinical Range Track */}
      <div className="relative mt-3.5 h-3.5 flex items-center">
        <div className="relative h-2 w-full overflow-hidden rounded-full bg-red-400/80">
          <div
            className="absolute top-0 bottom-0 bg-emerald-500"
            style={{
              left: `${geom.healthyStartPct}%`,
              width: `${geom.healthyWidthPct}%`,
            }}
          />
        </div>
        <div
          className={`absolute h-3.5 w-3.5 -translate-x-1/2 rounded-full border-2 border-white shadow ${
            geom.isAbnormal ? 'bg-red-600' : 'bg-emerald-600'
          }`}
          style={{ left: `${Math.max(3, Math.min(97, geom.markerPct))}%` }}
          title={`Value: ${displayValue} ${unit}`}
        />
      </div>
    </div>
  );
};
