export type AdminNavSection =
  | 'overview'
  | 'labs'
  | 'users'
  | 'catalog'
  | 'support'
  | 'compliance'
  | 'operations';

export type UserRole = 'patient' | 'lab_admin' | 'system_admin';
export type UserStatus = 'active' | 'disabled';
export type LabStatus = 'verified' | 'pending' | 'suspended';

export interface AdminSession {
  admin: AdminUser;
  token: string;
  mode: 'live' | 'demo';
  signed_in_at: string;
}

export interface AdminUser {
  _id: string;
  username: string;
  full_name: string;
  email: string;
  role: UserRole;
  status: UserStatus;
  lab_id: string | null;
  failed_login_attempts: number;
  is_locked: boolean;
  created_at: string;
  last_login_at: string | null;
}

export interface LabBranch {
  branch_name: string;
  city: string;
  phone: string;
}

export interface PartnerLab {
  _id: string;
  name: string;
  accreditation_number: string;
  status: LabStatus;
  contact_email: string;
  contact_phone: string;
  branches: LabBranch[];
  assigned_lab_admin_ids: string[];
  created_at: string;
  verified_at: string | null;
  suspension_reason: string | null;
}

export interface LabDelivery {
  _id: string;
  lab_id: string;
  lab_name: string;
  pushed_by_lab_admin_id: string;
  target_profile_id: string;
  report_id: string;
  external_lab_report_id: string;
  status: 'delivered' | 'failed';
  created_at: string;
}

export interface BiomarkerCatalogEntry {
  _id: string;
  canonical_key: string;
  display_name: string;
  loinc_code: string;
  category: string;
  default_unit: string;
  ref_min: number | null;
  ref_max: number | null;
  synonyms: string[];
  unit_conversions: Record<string, number>;
  updated_at: string;
}

export interface UnmatchedBiomarker {
  _id: string;
  raw_name: string;
  sample_unit: string;
  lab_source: string;
  occurrences: number;
  last_seen_at: string;
  suggested_canonical_key: string;
}

export interface SupportTicket {
  _id: string;
  ticket_code: string;
  user_id: string;
  username: string;
  subject: string;
  query: string;
  category: string;
  is_resolved: boolean;
  admin_reply: string | null;
  responded_by_admin_id: string | null;
  responded_at: string | null;
  user_rating: number | null;
  created_at: string;
}

export type AuditCategory =
  | 'DOCTOR_ACCESS'
  | 'FAMILY_ACCESS'
  | 'LAB_DELIVERY'
  | 'SYSTEM_SECURITY'
  | 'ADMIN_ACTION';

export interface AuditLogEntry {
  _id: string;
  category: AuditCategory;
  event_type: string;
  actor_id: string;
  actor_label: string;
  target_id: string;
  summary: string;
  ip_address: string;
  reason?: string;
  metadata?: Record<string, unknown>;
  created_at: string;
}

export interface TemporaryAccessGrant {
  _id: string;
  pass_code: string;
  access_token_hash_preview: string;
  profile_id: string;
  shared_report_count: number;
  duration_label: string;
  has_otp: boolean;
  view_count: number;
  expires_at: string;
  is_revoked: boolean;
  revoked_by_admin?: boolean;
  created_at: string;
}

export interface BroadcastAnnouncement {
  _id: string;
  title: string;
  message: string;
  audience: 'all_users' | 'patients' | 'lab_admins';
  severity: 'info' | 'success' | 'warning';
  sent_by_admin_id: string;
  recipient_count: number;
  created_at: string;
}

export interface PlatformConfig {
  maintenance_mode: boolean;
  maintenance_banner: string;
  ai_enrichment_enabled: boolean;
  max_upload_mb: number;
  max_doctor_share_days: number;
  ocr_clarity_strictness: 'relaxed' | 'standard' | 'strict';
  enforce_ai_disclaimer: boolean;
  updated_at: string;
}

export interface ServiceHealthItem {
  id: string;
  name: string;
  status: 'operational' | 'degraded' | 'down';
  latency_ms: number;
  uptime_pct: number;
  detail: string;
}

export interface TelemetrySnapshot {
  services: ServiceHealthItem[];
  pdpa_redactions: {
    patient_names: number;
    nic_numbers: number;
    phone_numbers: number;
    exact_dobs: number;
    doctor_names: number;
  };
  ocr_quality: {
    accepted_reports: number;
    retake_required: number;
    digital_pdf_pct: number;
    azure_doc_intel_pct: number;
  };
  ai_safety: {
    total_analyses_cached: number;
    safety_flagged_chats: number;
    avg_ai_latency_ms: number;
    provider: string;
  };
  ingestion_series: {
    day: string;
    user_uploads: number;
    lab_delivered: number;
    retakes: number;
  }[];
  ticket_series: {
    day: string;
    opened: number;
    resolved: number;
  }[];
}

export interface ToastMessage {
  id: string;
  title: string;
  description?: string;
  variant: 'success' | 'warning' | 'error' | 'info';
}
