/** Pure calculation, range-bar geometry, filtering, and form validation helpers for Lab Admin Web. */

import type {
  BiomarkerStatus,
  DeliveryStatus,
  LabBiomarker,
  LabDashboardStats,
  LabDeliveryRecord,
} from '../types/lab';

export interface RangeBarGeometry {
  healthyStartPct: number;
  healthyWidthPct: number;
  markerPct: number;
  isAbnormal: boolean;
  resolvedStatus: BiomarkerStatus;
}

/**
 * Computes percentage track coordinates for a visual BiomarkerRangeBar card.
 * Mirrors the Flutter `BiomarkerRangeBar` logic so Web and Mobile stay consistent.
 */
export function computeRangeBarGeometry(biomarker: LabBiomarker): RangeBarGeometry {
  const value = biomarker.canonical_value ?? biomarker.value_numeric ?? 0;
  const rawMin = biomarker.ref_min ?? 0;
  const rawMax = biomarker.ref_max ?? rawMin + 100;
  const effMin = rawMin;
  const effMax = rawMax <= effMin ? effMin + 1 : rawMax;

  const span = effMax - effMin;
  const lowerBuffer = effMin > 0 ? span * 0.6 : 0;
  const displayMin = Math.max(0, effMin - lowerBuffer);
  const candidateMax = effMax + span * 0.8;
  const displayMax = value > candidateMax ? value * 1.15 : candidateMax;
  const totalRange = displayMax - displayMin > 0 ? displayMax - displayMin : 1;

  const clamp01 = (n: number) => Math.max(0, Math.min(1, n));
  const startFrac = clamp01((effMin - displayMin) / totalRange);
  const endFrac = clamp01((effMax - displayMin) / totalRange);
  const markerFrac = clamp01((value - displayMin) / totalRange);

  let resolvedStatus: BiomarkerStatus = biomarker.status;
  if (resolvedStatus === 'unknown' && biomarker.value_numeric !== null) {
    if (biomarker.ref_min != null && value < biomarker.ref_min) {
      resolvedStatus = 'low';
    } else if (biomarker.ref_max != null && value > biomarker.ref_max) {
      resolvedStatus = 'high';
    } else if (biomarker.ref_min != null || biomarker.ref_max != null) {
      resolvedStatus = 'normal';
    }
  }

  const isAbnormal =
    resolvedStatus === 'high' ||
    resolvedStatus === 'low' ||
    resolvedStatus === 'abnormal' ||
    Boolean(biomarker.is_high) ||
    Boolean(biomarker.is_low);

  return {
    healthyStartPct: Math.round(startFrac * 1000) / 10,
    healthyWidthPct: Math.max(5, Math.round((endFrac - startFrac) * 1000) / 10),
    markerPct: Math.round(markerFrac * 1000) / 10,
    isAbnormal,
    resolvedStatus,
  };
}

/** Computes live KPI metrics for the Lab Admin Dashboard from delivery records. */
export function computeDashboardStats(
  deliveries: LabDeliveryRecord[],
  todayIso: string = new Date().toISOString().slice(0, 10)
): LabDashboardStats {
  const delivered = deliveries.filter((d) => d.status === 'delivered');
  const failedOrRetake = deliveries.filter(
    (d) => d.status === 'retake_required' || d.status === 'failed'
  );
  const deliveredToday = delivered.filter((d) => d.delivered_at.startsWith(todayIso)).length;
  const total = deliveries.length;
  const successRate = total > 0 ? Math.round((delivered.length / total) * 1000) / 10 : 100;

  return {
    delivered_today: deliveredToday,
    total_verified: delivered.length,
    needs_retake_or_failed: failedOrRetake.length,
    success_rate_pct: successRate,
  };
}

/** Normalizes a phone string into comparable digits (handles +94 and leading 0). */
export function normalizeMobileDigits(raw: string): string {
  const digits = raw.replace(/\D+/g, '');
  if (digits.startsWith('94') && digits.length >= 11) {
    return digits.slice(2);
  }
  if (digits.startsWith('0') && digits.length >= 10) {
    return digits.slice(1);
  }
  return digits;
}

/** Matches a stored mobile number against a partial or full typed mobile query. */
export function mobileMatchesQuery(storedMobile: string, query: string): boolean {
  const qDigits = query.replace(/\D+/g, '');
  if (!qDigits) return false;
  const storedDigits = storedMobile.replace(/\D+/g, '');
  if (!storedDigits) return false;

  const qNorm = normalizeMobileDigits(qDigits);
  const sNorm = normalizeMobileDigits(storedDigits);
  let qPartial = qDigits.startsWith('0') ? qDigits.slice(1) : qDigits;
  if (qPartial.startsWith('94') && qPartial.length > 2) {
    qPartial = qPartial.slice(2);
  }

  return (
    storedDigits.includes(qDigits) ||
    (qNorm.length > 0 && sNorm.includes(qNorm)) ||
    (qPartial.length > 0 && sNorm.includes(qPartial))
  );
}

/** Filters delivery rows by status tab and search keyword (mobile number, name, title, file). */
export function filterDeliveries(
  deliveries: LabDeliveryRecord[],
  statusFilter: DeliveryStatus | 'all',
  searchQuery: string
): LabDeliveryRecord[] {
  const q = searchQuery.trim().toLowerCase();
  return deliveries.filter((row) => {
    if (statusFilter !== 'all' && row.status !== statusFilter) {
      return false;
    }
    if (!q) return true;
    return (
      mobileMatchesQuery(row.patient_mobile, q) ||
      row.patient_mobile.toLowerCase().includes(q) ||
      (row.patient_name ?? '').toLowerCase().includes(q) ||
      row.report_title.toLowerCase().includes(q) ||
      row.filename.toLowerCase().includes(q)
    );
  });
}

/** Validates required Push Lab Report delivery inputs before calling the API. */
export function validateDeliveryPayload(params: {
  patientMobile: string;
  reportTitle: string;
  testDate: string;
  biomarkers: LabBiomarker[];
}): string | null {
  const mobileDigits = params.patientMobile.replace(/\D+/g, '');
  if (mobileDigits.length < 9 || mobileDigits.length > 15) {
    return 'Please enter a valid patient mobile number (e.g., 077 412 8890 or +94 77 412 8890).';
  }
  if (params.reportTitle.trim().length < 2) {
    return 'Report title must be at least 2 characters.';
  }
  if (!/^\d{4}-\d{2}-\d{2}$/.test(params.testDate.trim())) {
    return 'Test date must use YYYY-MM-DD format.';
  }
  if (params.biomarkers.length === 0) {
    return 'At least one extracted biomarker is required to deliver a verified report.';
  }
  for (const bio of params.biomarkers) {
    if (!bio.name.trim()) {
      return 'Every biomarker must have a name.';
    }
    if (bio.value_numeric !== null && bio.value_numeric < 0) {
      return `Biomarker "${bio.name}" cannot have a negative numeric value.`;
    }
  }
  return null;
}
