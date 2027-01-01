/** HTTP client for BioLens Lab Admin Portal talking to `core-api` and `ocr-pii-service`. */

import type {
  DeliveryStatus,
  LabBiomarker,
  LabBranchProfile,
  LabDashboardStats,
  LabDeliveryRecord,
  LabExtractPreview,
  LabPatientCandidate,
} from '../types/lab';

const CORE_API_URL = (import.meta.env.VITE_CORE_API_URL as string | undefined)?.replace(/\/$/, '') || 'http://127.0.0.1:8001';
const OCR_API_URL = (import.meta.env.VITE_OCR_API_URL as string | undefined)?.replace(/\/$/, '') || 'http://127.0.0.1:8000';

export class LabApiError extends Error {
  status: number;
  code: string;

  constructor(message: string, status = 500, code = 'api_error') {
    super(message);
    this.name = 'LabApiError';
    this.status = status;
    this.code = code;
  }
}

async function parseJsonOrThrow<T>(res: Response): Promise<T> {
  if (!res.ok) {
    let message = `Request failed with HTTP ${res.status}`;
    let code = 'api_error';
    try {
      const err = (await res.json()) as { error?: string; message?: string; detail?: string };
      message = err.message || err.detail || message;
      code = err.error || code;
    } catch {
      // Keep default status message
    }
    throw new LabApiError(message, res.status, code);
  }
  return (await res.json()) as T;
}

export async function fetchLabBranch(labId: string): Promise<LabBranchProfile> {
  const res = await fetch(`${CORE_API_URL}/api/v1/labs/me`, {
    headers: { 'X-Lab-Id': labId },
  });
  return parseJsonOrThrow<LabBranchProfile>(res);
}

export async function updateLabBranch(
  labId: string,
  updates: Partial<Pick<LabBranchProfile, 'branch_name' | 'address' | 'phone' | 'email'>>
): Promise<LabBranchProfile> {
  const res = await fetch(`${CORE_API_URL}/api/v1/labs/me`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json', 'X-Lab-Id': labId },
    body: JSON.stringify(updates),
  });
  return parseJsonOrThrow<LabBranchProfile>(res);
}

export async function lookupPatients(query: string): Promise<LabPatientCandidate[]> {
  const res = await fetch(
    `${CORE_API_URL}/api/v1/labs/patients/lookup?q=${encodeURIComponent(query)}`
  );
  return parseJsonOrThrow<LabPatientCandidate[]>(res);
}

export async function fetchDeliveries(
  labId: string,
  status?: DeliveryStatus | 'all',
  search?: string
): Promise<{ stats: LabDashboardStats; deliveries: LabDeliveryRecord[] }> {
  const params = new URLSearchParams();
  if (status && status !== 'all') params.set('status', status);
  if (search && search.trim()) params.set('search', search.trim());
  const qs = params.toString() ? `?${params.toString()}` : '';
  const res = await fetch(`${CORE_API_URL}/api/v1/labs/deliveries${qs}`, {
    headers: { 'X-Lab-Id': labId },
  });
  return parseJsonOrThrow<{ stats: LabDashboardStats; deliveries: LabDeliveryRecord[] }>(res);
}

export async function extractReportPreview(
  file: File,
  pdfPassword?: string
): Promise<LabExtractPreview> {
  const form = new FormData();
  form.append('file', file);
  if (pdfPassword && pdfPassword.trim()) {
    form.append('pdf_password', pdfPassword.trim());
  }

  // Try core-api proxy first; if core-api is offline locally, fall back to direct ocr-pii-service
  try {
    const res = await fetch(`${CORE_API_URL}/api/v1/labs/extract-preview`, {
      method: 'POST',
      body: form,
    });
    return await parseJsonOrThrow<LabExtractPreview>(res);
  } catch (err) {
    if (err instanceof LabApiError) {
      throw err;
    }
    const directForm = new FormData();
    directForm.append('file', file);
    directForm.append('auto_save', 'false');
    directForm.append('source', 'Lab Delivered');
    if (pdfPassword && pdfPassword.trim()) {
      directForm.append('pdf_password', pdfPassword.trim());
    }
    const directRes = await fetch(`${OCR_API_URL}/reports/extract`, {
      method: 'POST',
      body: directForm,
    });
    return parseJsonOrThrow<LabExtractPreview>(directRes);
  }
}

export async function createLabDelivery(
  labId: string,
  payload: {
    target_user_id: string;
    target_profile_id: string;
    patient_mobile: string;
    patient_name?: string | null;
    report_title: string;
    test_date: string;
    filename: string;
    report_hash: string;
    status: DeliveryStatus;
    biomarkers: LabBiomarker[];
    notes?: string | null;
  }
): Promise<LabDeliveryRecord> {
  const res = await fetch(`${CORE_API_URL}/api/v1/labs/deliveries`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'X-Lab-Id': labId },
    body: JSON.stringify(payload),
  });
  return parseJsonOrThrow<LabDeliveryRecord>(res);
}
