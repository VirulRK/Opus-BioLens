import { describe, expect, it } from 'vitest';
import {
  validateCatalogUpsert,
  validateUserRoleChange,
  validateUserStatusChange,
} from './adminGuards';
import { buildAuditCsv, sanitizeCsvCell } from './exportUtils';
import type { AdminUser, AuditLogEntry, BiomarkerCatalogEntry } from '../types/admin';

const sampleUsers: AdminUser[] = [
  {
    _id: 'admin_1',
    username: 'virul_admin',
    full_name: 'Virul Randinu',
    email: 'admin@biolens.lk',
    role: 'system_admin',
    status: 'active',
    lab_id: null,
    failed_login_attempts: 0,
    is_locked: false,
    created_at: '2026-10-01T00:00:00Z',
    last_login_at: null,
  },
  {
    _id: 'patient_1',
    username: 'kamala_p',
    full_name: 'Kamala Perera',
    email: 'kamala@example.com',
    role: 'patient',
    status: 'active',
    lab_id: null,
    failed_login_attempts: 0,
    is_locked: false,
    created_at: '2026-10-02T00:00:00Z',
    last_login_at: null,
  },
];

const sampleCatalog: BiomarkerCatalogEntry[] = [
  {
    _id: 'fasting_glucose',
    canonical_key: 'fasting_glucose',
    display_name: 'Fasting Blood Glucose',
    loinc_code: '1558-6',
    category: 'Metabolic',
    default_unit: 'mg/dL',
    ref_min: 70,
    ref_max: 99,
    synonyms: ['FBS', 'Fasting Glucose'],
    unit_conversions: { 'mmol/L': 18.0182 },
    updated_at: '2026-10-01T00:00:00Z',
  },
];

describe('adminGuards', () => {
  it('blocks self-lockout and last active admin deactivation', () => {
    const selfRes = validateUserStatusChange(sampleUsers, 'admin_1', 'admin_1', 'disabled');
    expect(selfRes.ok).toBe(false);

    const lastAdminRes = validateUserStatusChange(sampleUsers, 'other_admin', 'admin_1', 'disabled');
    expect(lastAdminRes.ok).toBe(false);

    const patientRes = validateUserStatusChange(sampleUsers, 'admin_1', 'patient_1', 'disabled');
    expect(patientRes.ok).toBe(true);
  });

  it('requires lab_id when promoting a user to lab_admin', () => {
    const missingLab = validateUserRoleChange(sampleUsers, 'admin_1', 'patient_1', 'lab_admin', null);
    expect(missingLab.ok).toBe(false);

    const withLab = validateUserRoleChange(sampleUsers, 'admin_1', 'patient_1', 'lab_admin', 'lab_1');
    expect(withLab.ok).toBe(true);
  });

  it('rejects inverted reference ranges and synonym collisions', () => {
    const badRange = validateCatalogUpsert(sampleCatalog, {
      canonical_key: 'ldl_cholesterol',
      display_name: 'LDL Cholesterol',
      loinc_code: '13457-7',
      category: 'Lipid',
      default_unit: 'mg/dL',
      ref_min: 150,
      ref_max: 100,
      synonyms: ['LDL-C'],
      unit_conversions: {},
    });
    expect(badRange.ok).toBe(false);

    const synCollision = validateCatalogUpsert(sampleCatalog, {
      canonical_key: 'random_glucose',
      display_name: 'Random Glucose',
      loinc_code: '2345-7',
      category: 'Metabolic',
      default_unit: 'mg/dL',
      ref_min: 70,
      ref_max: 140,
      synonyms: ['fbs'],
      unit_conversions: {},
    });
    expect(synCollision.ok).toBe(false);
    expect(synCollision.error).toContain('Synonym conflict');
  });
});

describe('exportUtils', () => {
  it('neutralizes formula injection characters in CSV cells', () => {
    expect(sanitizeCsvCell('=CMD|calc')).toBe(`"'=CMD|calc"`);
    expect(sanitizeCsvCell('+1+1')).toBe(`"'+1+1"`);
    expect(sanitizeCsvCell('-2')).toBe(`"'-2"`);
    expect(sanitizeCsvCell('@SUM(A1)')).toBe(`"'@SUM(A1)"`);
    expect(sanitizeCsvCell('Normal "quoted" text')).toBe(`"Normal ""quoted"" text"`);
  });

  it('builds a valid header + sanitized row CSV string', () => {
    const logs: AuditLogEntry[] = [
      {
        _id: 'audit_1',
        created_at: '2026-12-27T00:00:00Z',
        category: 'ADMIN_ACTION',
        event_type: 'LAB_APPROVED',
        actor_id: 'admin_1',
        actor_label: 'virul_admin',
        target_id: 'lab_1',
        ip_address: 'client-local',
        summary: '=HYPERLINK("http://evil.example")',
      },
    ];
    const csv = buildAuditCsv(logs);
    expect(csv.split('\n')).toHaveLength(2);
    expect(csv).toContain(`"'=HYPERLINK(""http://evil.example"")"`);
  });
});
