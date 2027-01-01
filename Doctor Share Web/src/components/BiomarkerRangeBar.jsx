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

const LOW_ZONE_END = 26;
const HIGH_ZONE_START = 74;

function clamp(value, min, max) {
  return Math.min(max, Math.max(min, value));
}

function resolveZone(status, value, refMin, refMax, hasMin, hasMax) {
  if (status === BIOMARKER_STATUS.LOW) return 'low';
  if (status === BIOMARKER_STATUS.HIGH) return 'high';
  if (status === BIOMARKER_STATUS.NORMAL) return 'normal';

  if (hasMin && value < refMin) return 'low';
  if (hasMax && value > refMax) return 'high';
  if (status === BIOMARKER_STATUS.CRITICAL) {
    if (hasMax && value > refMax) return 'high';
    if (hasMin && value < refMin) return 'low';
    return 'high';
  }
  return 'normal';
}

function computeRangeGeometry(status, value, refMin, refMax) {
  const hasMin = typeof refMin === 'number' && Number.isFinite(refMin);
  const hasMax = typeof refMax === 'number' && Number.isFinite(refMax);
  const hasValue = typeof value === 'number' && Number.isFinite(value);

  if (!hasValue || (!hasMin && !hasMax)) {
    return null;
  }

  const activeZone = resolveZone(status, value, refMin, refMax, hasMin, hasMax);

  if (hasMin && hasMax && refMax > refMin) {
    const span = refMax - refMin;
    let markerPct;

    if (activeZone === 'low') {
      const ratio = clamp((refMin - value) / (span * 0.5), 0, 1);
      markerPct = clamp(22 - ratio * 16, 6, 22);
    } else if (activeZone === 'high') {
      const ratio = clamp((value - refMax) / (span * 0.5), 0, 1);
      markerPct = clamp(78 + ratio * 16, 78, 94);
    } else {
      const ratio = clamp((value - refMin) / span, 0, 1);
      markerPct = clamp(30 + ratio * 40, 30, 70);
    }

    return {
      activeZone,
      markerPct,
      zones: [
        { key: 'low', flex: LOW_ZONE_END, tone: 'alert' },
        { key: 'normal', flex: HIGH_ZONE_START - LOW_ZONE_END, tone: 'normal' },
        { key: 'high', flex: 100 - HIGH_ZONE_START, tone: 'alert' },
      ],
    };
  }

  if (hasMin) {
    const anchor = Math.max(Math.abs(refMin), 1);
    const markerPct =
      activeZone === 'low'
        ? clamp(28 - clamp((refMin - value) / (anchor * 0.5), 0, 1) * 20, 6, 28)
        : clamp(40 + clamp((value - refMin) / (anchor * 0.8), 0, 1) * 52, 40, 92);

    return {
      activeZone,
      markerPct,
      zones: [
        { key: 'low', flex: 34, tone: 'alert' },
        { key: 'normal', flex: 66, tone: 'normal' },
      ],
    };
  }

  const anchor = Math.max(Math.abs(refMax), 1);
  const markerPct =
    activeZone === 'high'
      ? clamp(72 + clamp((value - refMax) / (anchor * 0.5), 0, 1) * 20, 72, 94)
      : clamp(8 + clamp(value / anchor, 0, 1) * 52, 8, 60);

  return {
    activeZone,
    markerPct,
    zones: [
      { key: 'normal', flex: 66, tone: 'normal' },
      { key: 'high', flex: 34, tone: 'alert' },
    ],
  };
}

export function BiomarkerRangeBar({ biomarker }) {
  const status = normalizeBiomarkerStatus(biomarker?.status);
  const statusLabel =
    BIOMARKER_STATUS_LABELS[status] || BIOMARKER_STATUS_LABELS.unknown;
  const rangeText = formatReferenceRange(biomarker);
  const valueText = formatBiomarkerValue(biomarker);
  const unit = biomarker?.unit ? ` ${biomarker.unit}` : '';
  const geometry = computeRangeGeometry(
    status,
    biomarker?.value_numeric,
    biomarker?.ref_min,
    biomarker?.ref_max
  );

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
            {geometry.zones.map((zone) => {
              const isActive = zone.key === geometry.activeZone;
              const toneClass = isActive ? `is-${zone.tone}` : '';
              return (
                <div
                  key={zone.key}
                  className={`range-bar-zone ${toneClass}`}
                  style={{ flexGrow: zone.flex }}
                />
              );
            })}
          </div>
          <div
            className="range-bar-marker-rail"
            style={{ transform: `translateX(${geometry.markerPct}%)` }}
          >
            <div className="range-bar-marker" />
          </div>
        </div>
      ) : null}
    </div>
  );
}
