import React, { useId, useState } from 'react';
import { TrendingUp } from 'lucide-react';
import { TRAJECTORY_SERIES } from '../../data/mockData';

interface TrendLineChartProps {
  biomarkerName: string;
  title?: string;
  refText?: string;
}

export const TrendLineChart: React.FC<TrendLineChartProps> = ({
  biomarkerName,
  title: customTitle,
  refText: customRefText,
}) => {
  const gradId = useId();
  const [hoveredIdx, setHoveredIdx] = useState<number | null>(null);

  let data = TRAJECTORY_SERIES[biomarkerName];
  if (!data) {
    const lower = (biomarkerName || '').toLowerCase();
    const matchedKey = Object.keys(TRAJECTORY_SERIES).find(
      (k) => k.toLowerCase().includes(lower) || lower.includes(k.toLowerCase())
    );
    data = matchedKey ? TRAJECTORY_SERIES[matchedKey] : TRAJECTORY_SERIES['Fasting Blood Glucose'];
  }

  const values = data.values;
  const labels = data.labels;
  const refMin = data.refMin;
  const refMax = data.refMax;
  const title = customTitle || data.title;
  const refText = customRefText || data.refText;

  const W = 560;
  const H = 185;
  const padL = 36;
  const padR = 36;
  const padT = 28;
  const padB = 30;
  const innerW = W - padL - padR;
  const innerH = H - padT - padB;

  const dataMin = Math.min(...values);
  const dataMax = Math.max(...values);
  const boundMin = Math.min(dataMin, refMin);
  const boundMax = Math.max(dataMax, refMax);
  const span = boundMax - boundMin > 0 ? boundMax - boundMin : 1;

  const minY = Math.max(0, boundMin - span * 0.22);
  const maxY = boundMax + span * 0.25;

  const getY = (val: number) => {
    const clamped = Math.max(minY, Math.min(maxY, val));
    const frac = (clamped - minY) / (maxY - minY);
    return padT + innerH - frac * innerH;
  };

  const getX = (i: number) => {
    if (values.length <= 1) return W / 2;
    return padL + (i * innerW) / (values.length - 1);
  };

  const refTopY = getY(refMax);
  const refBottomY = getY(refMin);
  const refBandH = Math.max(4, refBottomY - refTopY);

  const pts = values.map((v, i) => ({ x: getX(i), y: getY(v), v, label: labels[i] || '' }));
  const linePath = pts.map((p, i) => `${i === 0 ? 'M' : 'L'} ${p.x.toFixed(1)} ${p.y.toFixed(1)}`).join(' ');
  const areaPath = `${linePath} L ${pts[pts.length - 1].x.toFixed(1)} ${(padT + innerH).toFixed(1)} L ${pts[0].x.toFixed(1)} ${(padT + innerH).toFixed(1)} Z`;

  return (
    <div className="bl-card" style={{ padding: '18px 20px' }}>
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 12,
          flexWrap: 'wrap',
          marginBottom: 12,
        }}
      >
        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: 8,
            fontSize: 15,
            fontWeight: 800,
            color: 'var(--bl-text)',
          }}
        >
          <span style={{ color: 'var(--bl-forest)', display: 'flex' }}>
            <TrendingUp size={19} />
          </span>
          <span>{title}</span>
        </div>
        <span className="pill pill-mint">{refText}</span>
      </div>

      <div className="chart-wrap">
        {hoveredIdx !== null && pts[hoveredIdx] && (
          <div
            className="chart-tooltip visible"
            style={{
              left: `${(pts[hoveredIdx].x / W) * 100}%`,
              top: `${(pts[hoveredIdx].y / H) * 100}%`,
            }}
          >
            {pts[hoveredIdx].label}:{' '}
            {pts[hoveredIdx].v % 1 === 0 ? Math.round(pts[hoveredIdx].v) : pts[hoveredIdx].v.toFixed(1)}{' '}
            {data.unit}
          </div>
        )}

        <svg viewBox={`0 0 ${W} ${H}`} style={{ width: '100%', height: 'auto', display: 'block', overflow: 'visible' }}>
          <defs>
            <linearGradient id={gradId} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor="#1B5E20" stopOpacity="0.18" />
              <stop offset="100%" stopColor="#1B5E20" stopOpacity="0.01" />
            </linearGradient>
          </defs>

          <rect x="0" y={refTopY} width={W} height={refBandH} rx="6" fill="#E8F5E9" opacity="0.88" />
          <line
            x1="0"
            y1={refTopY}
            x2={W}
            y2={refTopY}
            stroke="#1B5E20"
            strokeOpacity="0.4"
            strokeWidth="1.3"
            strokeDasharray="5,4"
          />
          <text x="6" y={refTopY - 5} fontSize="10.5" fontWeight="700" fill="#1B5E20" opacity="0.75">
            Healthy Upper Limit
          </text>

          <path d={areaPath} fill={`url(#${gradId})`} />
          <path d={linePath} fill="none" stroke="#1B5E20" strokeWidth="3.5" strokeLinecap="round" strokeLinejoin="round" />

          {pts.map((p, idx) => {
            const valTxt = p.v % 1 === 0 ? String(Math.round(p.v)) : p.v.toFixed(1);
            const outOfRange = p.v > refMax || p.v < refMin;
            return (
              <g
                key={`${p.label}-${idx}`}
                style={{ cursor: 'pointer' }}
                onMouseEnter={() => setHoveredIdx(idx)}
                onMouseLeave={() => setHoveredIdx(null)}
              >
                <circle cx={p.x} cy={p.y} r="14" fill="transparent" />
                <circle cx={p.x} cy={p.y} r="6" fill={outOfRange ? '#DC2626' : '#1B5E20'} />
                <circle cx={p.x} cy={p.y} r="2.5" fill="#FFFFFF" />
                <text
                  x={p.x}
                  y={p.y - 12}
                  textAnchor="middle"
                  fontSize="12.5"
                  fontWeight="900"
                  fill={outOfRange ? '#DC2626' : '#111827'}
                >
                  {valTxt}
                </text>
                <text x={p.x} y={H - 6} textAnchor="middle" fontSize="11.5" fontWeight="600" fill="#6B7280">
                  {p.label}
                </text>
              </g>
            );
          })}
        </svg>
      </div>

      <div
        style={{
          marginTop: 12,
          padding: '10px 14px',
          borderRadius: 14,
          background: 'var(--bl-bg)',
          border: '1px solid var(--bl-border)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 12,
          flexWrap: 'wrap',
          fontSize: 13.5,
        }}
      >
        <span style={{ color: 'var(--bl-text-secondary)' }}>
          Trend: <strong style={{ color: 'var(--bl-text)' }}>{data.direction}</strong>
        </span>
        <span style={{ color: 'var(--bl-text-secondary)' }}>
          Net: <strong style={{ color: 'var(--bl-forest)' }}>{data.netChange}</strong>
        </span>
      </div>
    </div>
  );
};
