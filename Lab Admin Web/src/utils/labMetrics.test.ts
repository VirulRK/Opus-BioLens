import { describe, expect, it } from 'vitest';
import type { LabBiomarker, LabDeliveryRecord } from '../types/lab';
import {
  computeDashboardStats,
  computeRangeBarGeometry,
  filterDeliveries,
  mobileMatchesQuery,
  validateDeliveryPayload,
} from './labMetrics';

describe('labMetrics utilities', () => {
  it('computes range bar geometry and flags elevated biomarkers', () => {
    const highGlucose: LabBiomarker = {
      canonical_key: 'fasting_glucose',
      name: 'Fasting Blood Glucose',
      value_raw: '118',
      value_numeric: 118,
      unit: 'mg/dL',
      ref_min: 70,
      ref_max: 99,
      reference_range: '70 - 99',
      status: 'unknown',
    };

    const geom = computeRangeBarGeometry(highGlucose);
    expect(geom.resolvedStatus).toBe('high');
    expect(geom.isAbnormal).toBe(true);
    expect(geom.markerPct).toBeGreaterThan(geom.healthyStartPct + geom.healthyWidthPct - 1);
  });

  it('computes accurate dashboard KPI stats and success rate', () => {
    const sample: LabDeliveryRecord[] = [
      {
        id: 'del_1',
        lab_id: 'lab_1',
        lab_name: 'Asiri Health',
        target_user_id: 'u1',
        target_profile_id: 'p1',
        patient_mobile: '077 412 8890',
        patient_name: 'Vidath Abeywardena',
        report_title: 'Glycemic Panel',
        test_date: '2027-01-01',
        filename: 'glycemic.pdf',
        report_hash: 'h1',
        status: 'delivered',
        biomarker_count: 2,
        abnormal_count: 1,
        biomarkers: [],
        delivered_at: '2027-01-01T08:30:00Z',
      },
      {
        id: 'del_2',
        lab_id: 'lab_1',
        lab_name: 'Asiri Health',
        target_user_id: 'u2',
        target_profile_id: 'p2',
        patient_mobile: '071 584 2219',
        patient_name: 'Kamala Perera',
        report_title: 'Blurry Photo',
        test_date: '2027-01-01',
        filename: 'blur.jpg',
        report_hash: 'h2',
        status: 'retake_required',
        biomarker_count: 0,
        abnormal_count: 0,
        biomarkers: [],
        delivered_at: '2027-01-01T09:00:00Z',
      },
    ];

    const stats = computeDashboardStats(sample, '2027-01-01');
    expect(stats.delivered_today).toBe(1);
    expect(stats.total_verified).toBe(1);
    expect(stats.needs_retake_or_failed).toBe(1);
    expect(stats.success_rate_pct).toBe(50);

    const filtered = filterDeliveries(sample, 'delivered', '+94 77 412 8890');
    expect(filtered).toHaveLength(1);
    expect(filtered[0].id).toBe('del_1');
    expect(mobileMatchesQuery('077 412 8890', '077412')).toBe(true);
    expect(mobileMatchesQuery('077 412 8890', '+94774128890')).toBe(true);
  });

  it('validates push delivery inputs strictly', () => {
    expect(
      validateDeliveryPayload({
        patientMobile: '077',
        reportTitle: 'CBC',
        testDate: '2027-01-01',
        biomarkers: [],
      })
    ).toContain('mobile number');

    expect(
      validateDeliveryPayload({
        patientMobile: '077 412 8890',
        reportTitle: 'CBC',
        testDate: '01/01/2027',
        biomarkers: [
          {
            name: 'Hemoglobin',
            value_raw: '14.2',
            value_numeric: 14.2,
            status: 'normal',
          },
        ],
      })
    ).toContain('YYYY-MM-DD');

    expect(
      validateDeliveryPayload({
        patientMobile: '077 412 8890',
        reportTitle: 'CBC',
        testDate: '2027-01-01',
        biomarkers: [
          {
            name: 'Hemoglobin',
            value_raw: '-5',
            value_numeric: -5,
            status: 'low',
          },
        ],
      })
    ).toContain('negative');
  });
});
