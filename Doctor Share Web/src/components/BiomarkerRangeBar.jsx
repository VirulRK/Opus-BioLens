import {
  BIOMARKER_STATUS,
  BIOMARKER_STATUS_LABELS,
  UI_TEXT,
} from '../constants.js';
import {
  formatBiomarkerValue,
  formatReferenceRange,
  normalizeBiomarkerStatus,
} from '../utils/formatters.js';

function computeRangeGeometry(value, refMin, refMax) {
  const hasMin = typeof refMin === 'number' && Number.isFinite(refMin);
  const hasMax = typeof refMax === 'number' && Number.isFinite(refMax);
  const hasValue = typeof value === 'number' && Number.isFinite(value);

  if (!hasValue || (!hasMin && !hasMax)) {
    return null;
  }

  let domainMin;
  let domainMax;
  let bandStart;
  let bandEnd;

  if (hasMin && hasMax && refMax > refMin) {
    const span = refMax - refMin;
    const padding = span * 0.4;
    domainMin = Math.min(refMin - padding, value - span * 0.1);
    domainMax = Math.max(refMax + padding, value + span * 0.1);
    bandStart = ((refMin - domainMin) / (domainMax - domainMin)) * 100;
    bandEnd = ((refMax - domainMin) / (domainMax - domainMin)) * 100;
  } else if (hasMin) {
    const anchor = Math.max(Math.abs(refMin), Math.abs(value), 1);
    domainMin = Math.min(refMin - anchor * 0.5, value - anchor * 0.1);
    domainMax = Math.max(refMin + anchor * 0.8, value + anchor * 0.1);
    bandStart = ((refMin - domainMin) / (domainMax - domainMin)) * 100;
    bandEnd = 100;
  } else {
    const anchor = Math.max(Math.abs(refMax), Math.abs(value), 1);
    domainMin = Math.min(0, refMax - anchor * 0.8, value - anchor * 0.1);
    domainMax = Math.max(refMax + anchor * 0.5, value + anchor * 0.1);
    bandStart = 0;
    bandEnd = ((refMax - domainMin) / (domainMax - domainMin)) * 100;
  }

  const totalDomain = domainMax - domainMin || 1;
  const rawMarker = ((value - domainMin) / totalDomain) * 100;
  const markerPct = Math.min(97, Math.max(3, rawMarker));
  const clampedStart = Math.min(92, Math.max(0, bandStart));
  const clampedEnd = Math.min(100, Math.max(clampedStart + 6, bandEnd));

  return {
    bandLeftPct: clampedStart,
    bandWidthPct: clampedEnd - clampedStart,
    markerPct,
  };
}

export function BiomarkerRangeBar({ biomarker }) {
  const status = normalizeBiomarkerStatus(biomarker?.status);
  const statusLabel = BIOMARKER_STATUS_LABELS[status] || BIOMARKER_STATUS_LABELS.unknown;
  const rangeText = formatReferenceRange(biomarker);
  const valueText = formatBiomarkerValue(biomarker);
  const unit = biomarker?.unit ? ` ${biomarker.unit}` : '';
  const geometry = computeRangeGeometry(
    biomarker?.value_numeric,
    biomarker?.ref_min,
    biomarker?.ref_max
  );

  const isAlert =
    status === BIOMARKER_STATUS.LOW ||
    status === BIOMARKER_STATUS.HIGH ||
    status === BIOMARKER_STATUS.CRITICAL;

  const ariaLabel = `${biomarker?.name || 'Biomarker'}: ${valueText}${unit}, reference range ${rangeText}, status ${statusLabel}`;

  return (
    <div className="bm-range-stack">
      <div className="bm-range-row">
        <span className="bm-range-key">{UI_TEXT.RANGE_COL}</span>
        <span className="bm-range-label tabular">{rangeText}</span>
      </div>
      {geometry ? (
        <div className="range-bar" role="img" aria-label={ariaLabel}>
          <div className="range-bar-track">
            <div
              className={`range-bar-fill ${isAlert ? 'is-alert' : 'is-normal'}`}
              style={{
                left: `${geometry.bandLeftPct}%`,
                width: `${geometry.bandWidthPct}%`,
              }}
            />
            <div
              className="range-bar-marker-rail"
              style={{ transform: `translateX(${geometry.markerPct}%)` }}
            >
              <div className="range-bar-marker" />
            </div>
          </div>
        </div>
      ) : null}
    </div>
  );
}
