/** Strict TypeScript models matching BioLens core-api & ocr-pii-service snake_case payloads. */

export type BiomarkerStatus = 'normal' | 'high' | 'low' | 'abnormal' | 'unknown';

export type DeliveryStatus = 'delivered' | 'retake_required' | 'failed';

export interface LabBiomarker {
  canonical_key?: string | null;
  loinc_code?: string | null;
  name: string;
  value_raw: string;
  value_numeric: number | null;
  canonical_value?: number | null;
  unit?: string | null;
  canonical_unit?: string | null;
  ref_min?: number | null;
  ref_max?: number | null;
  reference_range?: string | null;
  status: BiomarkerStatus;
  is_high?: boolean;
  is_low?: boolean;
}

export interface LabDeliveryRecord {
  id: string;
  lab_id: string;
  lab_name: string;
  report_id?: string | null;
  target_user_id: string;
  target_profile_id: string;
  patient_mobile: string;
  patient_name?: string | null;
  report_title: string;
  test_date: string;
  filename: string;
  report_hash: string;
  status: DeliveryStatus;
  biomarker_count: number;
  abnormal_count: number;
  biomarkers: LabBiomarker[];
  notes?: string | null;
  delivered_at: string;
}

export interface LabDashboardStats {
  delivered_today: number;
  total_verified: number;
  needs_retake_or_failed: number;
  success_rate_pct: number;
}

export interface LabBranchProfile {
  lab_id: string;
  lab_name: string;
  branch_name: string;
  accreditation_no: string;
  address: string;
  phone: string;
  email: string;
  verification_status: string;
}

export interface LabPatientCandidate {
  user_id: string;
  profile_id: string;
  mobile_number: string;
  full_name: string;
  display_label: string;
}

export interface LabExtractPreview {
  filename: string;
  report_hash: string;
  title: string;
  test_date?: string | null;
  is_medical_report: boolean;
  quality_decision: 'accepted' | 'retake_required';
  retake_reason?: string | null;
  ocr_engine: string;
  biomarkers: LabBiomarker[];
  warnings: string[];
}

export interface LabStaffSession {
  email: string;
  staffName: string;
  role: 'lab_admin';
  labId: string;
}

export interface LabToast {
  id: string;
  kind: 'success' | 'error' | 'info';
  message: string;
}
