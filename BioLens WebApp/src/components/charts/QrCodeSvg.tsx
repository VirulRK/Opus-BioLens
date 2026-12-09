import React, { useMemo } from 'react';

interface QrCodeSvgProps {
  seedText: string;
  size?: number;
}

export const QrCodeSvg: React.FC<QrCodeSvgProps> = ({ seedText, size = 118 }) => {
  const N = 21;

  const rects = useMemo(() => {
    let hash = 2166136261;
    for (let i = 0; i < seedText.length; i++) {
      hash ^= seedText.charCodeAt(i);
      hash = Math.imul(hash, 16777619);
    }

    const isFinder = (r: number, c: number) => {
      const inBox = (br: number, bc: number) => r >= br && r < br + 7 && c >= bc && c < bc + 7;
      return inBox(0, 0) || inBox(0, N - 7) || inBox(N - 7, 0);
    };

    const finderCell = (r: number, c: number) => {
      const lr = r < 7 ? r : r - (N - 7);
      const lc = c < 7 ? c : c - (N - 7);
      if (lr === 0 || lr === 6 || lc === 0 || lc === 6) return true;
      return lr >= 2 && lr <= 4 && lc >= 2 && lc <= 4;
    };

    const list: Array<{ x: number; y: number }> = [];
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        let on = false;
        if (isFinder(r, c)) {
          on = finderCell(r, c);
        } else if (
          (r === 7 && c < 8) ||
          (c === 7 && r < 8) ||
          (r === 7 && c >= N - 8) ||
          (c === N - 8 && r < 8) ||
          (r === N - 8 && c < 8) ||
          (c === 7 && r >= N - 8)
        ) {
          on = false;
        } else {
          hash = (Math.imul(hash ^ (r * 31 + c * 17), 1103515245) + 12345) >>> 0;
          on = (hash & 3) !== 0 && (hash & 1) === 1;
        }
        if (on) list.push({ x: c, y: r });
      }
    }
    return list;
  }, [seedText]);

  return (
    <svg
      viewBox={`-1 -1 ${N + 2} ${N + 2}`}
      width={size}
      height={size}
      fill="#1B5E20"
      shapeRendering="crispEdges"
      aria-label={`QR Code for ${seedText}`}
    >
      {rects.map((cell) => (
        <rect key={`${cell.x}-${cell.y}`} x={cell.x} y={cell.y} width="1" height="1" rx="0.18" />
      ))}
    </svg>
  );
};
