/**
 * Dedicated HTTP API client for the BioLens System Admin FastAPI service.
 * Separates network transport, authorization headers, and HTTP error handling
 * from React context state and UI components.
 */
import type {
  AdminUser,
  AuditLogEntry,
  BiomarkerCatalogEntry,
  BroadcastAnnouncement,
  LabStatus,
  PartnerLab,
  PlatformConfig,
  SupportTicket,
  TemporaryAccessGrant,
  UserRole,
  UserStatus,
} from '../types/admin';

const API_BASE =
  (import.meta.env.VITE_API_BASE_URL as string | undefined)?.replace(/\/$/, '') || '';

export class AdminApiError extends Error {
  readonly status: number;

  constructor(status: number, message: string) {
    super(message);
    this.name = 'AdminApiError';
    this.status = status;
  }
}

export function isLiveApiConfigured(): boolean {
  return Boolean(API_BASE);
}

async function requestJson<T>(
  path: string,
  options: {
    method?: string;
    token?: string;
    body?: unknown;
  } = {},
): Promise<T> {
  if (!API_BASE) {
    throw new AdminApiError(0, 'VITE_API_BASE_URL is not configured.');
  }

  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
  };
  if (options.token) {
    headers.Authorization = `Bearer ${options.token}`;
  }

  const res = await fetch(`${API_BASE}${path}`, {
    method: options.method ?? 'GET',
    headers,
    body: options.body !== undefined ? JSON.stringify(options.body) : undefined,
  });

  if (!res.ok) {
    const errBody = (await res.json().catch(() => ({}))) as { detail?: string; message?: string };
    throw new AdminApiError(
      res.status,
      errBody.detail || errBody.message || `Request failed with HTTP ${res.status}.`,
    );
  }

  return (await res.json()) as T;
}

export interface LiveBootstrapPayload {
  users: AdminUser[];
  labs: PartnerLab[];
  catalog: BiomarkerCatalogEntry[];
  tickets: SupportTicket[];
  auditLogs: AuditLogEntry[];
  grants: TemporaryAccessGrant[];
}

export const adminApi = {
  login(email: string, password: string) {
    return requestJson<{ access_token: string; token_type: string; admin: AdminUser }>(
      '/auth/login',
      { method: 'POST', body: { email, password } },
    );
  },

  async fetchBootstrapData(token: string): Promise<LiveBootstrapPayload> {
    const [users, labs, catalog, tickets, auditLogs, grants] = await Promise.all([
      requestJson<AdminUser[]>('/users', { token }),
      requestJson<PartnerLab[]>('/labs', { token }),
      requestJson<BiomarkerCatalogEntry[]>('/biomarker-catalog', { token }),
      requestJson<SupportTicket[]>('/support-tickets', { token }),
      requestJson<AuditLogEntry[]>('/audit-logs', { token }),
      requestJson<TemporaryAccessGrant[]>('/doctor-grants', { token }),
    ]);
    return { users, labs, catalog, tickets, auditLogs, grants };
  },

  registerLab(token: string, lab: Omit<PartnerLab, '_id' | 'created_at' | 'verified_at' | 'suspension_reason' | 'assigned_lab_admin_ids'>) {
    return requestJson<PartnerLab>('/labs', { method: 'POST', token, body: lab });
  },

  updateLabStatus(token: string, labId: string, status: LabStatus, reason: string) {
    return requestJson<PartnerLab>(`/labs/${labId}/status`, {
      method: 'PATCH',
      token,
      body: { status, reason },
    });
  },

  assignLabAdmin(token: string, labId: string, userId: string) {
    return requestJson<PartnerLab>(`/labs/${labId}/admins`, {
      method: 'POST',
      token,
      body: { user_id: userId },
    });
  },

  revokeLabAdmin(token: string, labId: string, userId: string) {
    return requestJson<PartnerLab>(`/labs/${labId}/admins/${userId}`, {
      method: 'DELETE',
      token,
    });
  },

  updateUserStatus(token: string, userId: string, status: UserStatus, reason: string) {
    return requestJson<AdminUser>(`/users/${userId}/status`, {
      method: 'PATCH',
      token,
      body: { status, reason },
    });
  },

  updateUserRole(
    token: string,
    userId: string,
    role: UserRole,
    labId: string | null,
    reason: string,
  ) {
    return requestJson<AdminUser>(`/users/${userId}/role`, {
      method: 'PATCH',
      token,
      body: { role, lab_id: labId, reason },
    });
  },

  unlockUser(token: string, userId: string) {
    return requestJson<AdminUser>(`/users/${userId}/unlock`, {
      method: 'POST',
      token,
    });
  },

  upsertBiomarker(token: string, entry: Omit<BiomarkerCatalogEntry, '_id' | 'updated_at'>) {
    return requestJson<BiomarkerCatalogEntry>(
      `/biomarker-catalog/${encodeURIComponent(entry.canonical_key)}`,
      {
        method: 'PUT',
        token,
        body: entry,
      },
    );
  },

  addBiomarkerSynonym(token: string, canonicalKey: string, synonym: string) {
    return requestJson<BiomarkerCatalogEntry>(
      `/biomarker-catalog/${encodeURIComponent(canonicalKey)}/synonyms`,
      {
        method: 'POST',
        token,
        body: { synonym },
      },
    );
  },

  deleteBiomarker(token: string, canonicalKey: string, reason: string) {
    return requestJson<{ deleted: boolean }>(
      `/biomarker-catalog/${encodeURIComponent(canonicalKey)}`,
      {
        method: 'DELETE',
        token,
        body: { reason },
      },
    );
  },

  replyTicket(token: string, ticketId: string, adminReply: string, isResolved: boolean) {
    return requestJson<SupportTicket>(`/support-tickets/${ticketId}/reply`, {
      method: 'POST',
      token,
      body: { admin_reply: adminReply, is_resolved: isResolved },
    });
  },

  revokeDoctorGrant(token: string, grantId: string, reason: string) {
    return requestJson<{ status: string; grant_id: string; revoked_at: string }>(
      `/doctor-grants/${grantId}/revoke`,
      {
        method: 'POST',
        token,
        body: { reason },
      },
    );
  },

  sendBroadcast(
    token: string,
    payload: {
      title: string;
      message: string;
      audience: BroadcastAnnouncement['audience'];
      severity: BroadcastAnnouncement['severity'];
    },
  ) {
    return requestJson<{ status: string; recipient_count: number; created_at: string }>(
      '/broadcasts',
      {
        method: 'POST',
        token,
        body: payload,
      },
    );
  },

  savePlatformConfig(token: string, config: PlatformConfig, reason: string) {
    const { updated_at: _ignored, ...rest } = config;
    return requestJson<PlatformConfig>('/config', {
      method: 'PUT',
      token,
      body: { ...rest, reason },
    });
  },
};
