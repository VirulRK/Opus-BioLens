import React, { createContext, useCallback, useContext, useEffect, useState } from 'react';
import {
  SEED_AUDIT_LOGS,
  SEED_BROADCASTS,
  SEED_CATALOG,
  SEED_CONFIG,
  SEED_DELIVERIES,
  SEED_GRANTS,
  SEED_LABS,
  SEED_TELEMETRY,
  SEED_TICKETS,
  SEED_UNMATCHED,
  SEED_USERS,
} from '../data/seedData';
import type {
  AdminSession,
  AdminUser,
  AuditLogEntry,
  BiomarkerCatalogEntry,
  BroadcastAnnouncement,
  LabDelivery,
  LabStatus,
  PartnerLab,
  PlatformConfig,
  SupportTicket,
  TelemetrySnapshot,
  TemporaryAccessGrant,
  ToastMessage,
  UnmatchedBiomarker,
  UserRole,
  UserStatus,
} from '../types/admin';

const STORAGE_KEY = 'biolens_admin_state_v1';
const SESSION_KEY = 'biolens_admin_session_v1';
const API_BASE = (import.meta.env.VITE_API_BASE_URL as string | undefined)?.replace(/\/$/, '') || '';

interface PersistedState {
  users: AdminUser[];
  labs: PartnerLab[];
  deliveries: LabDelivery[];
  catalog: BiomarkerCatalogEntry[];
  unmatched: UnmatchedBiomarker[];
  tickets: SupportTicket[];
  auditLogs: AuditLogEntry[];
  grants: TemporaryAccessGrant[];
  broadcasts: BroadcastAnnouncement[];
  config: PlatformConfig;
}

const DEFAULT_STATE: PersistedState = {
  users: SEED_USERS,
  labs: SEED_LABS,
  deliveries: SEED_DELIVERIES,
  catalog: SEED_CATALOG,
  unmatched: SEED_UNMATCHED,
  tickets: SEED_TICKETS,
  auditLogs: SEED_AUDIT_LOGS,
  grants: SEED_GRANTS,
  broadcasts: SEED_BROADCASTS,
  config: SEED_CONFIG,
};

function loadPersistedState(): PersistedState {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return DEFAULT_STATE;
    const parsed = JSON.parse(raw) as Partial<PersistedState>;
    return { ...DEFAULT_STATE, ...parsed };
  } catch {
    return DEFAULT_STATE;
  }
}

function loadSession(): AdminSession | null {
  try {
    const raw = localStorage.getItem(SESSION_KEY);
    return raw ? (JSON.parse(raw) as AdminSession) : null;
  } catch {
    return null;
  }
}

interface AdminContextValue {
  session: AdminSession | null;
  apiMode: 'live' | 'demo';
  users: AdminUser[];
  labs: PartnerLab[];
  deliveries: LabDelivery[];
  catalog: BiomarkerCatalogEntry[];
  unmatched: UnmatchedBiomarker[];
  tickets: SupportTicket[];
  auditLogs: AuditLogEntry[];
  grants: TemporaryAccessGrant[];
  broadcasts: BroadcastAnnouncement[];
  config: PlatformConfig;
  telemetry: TelemetrySnapshot;
  toasts: ToastMessage[];
  dismissToast: (id: string) => void;
  pushToast: (title: string, description?: string, variant?: ToastMessage['variant']) => void;
  signIn: (email: string, password: string) => Promise<{ ok: boolean; error?: string }>;
  signOut: () => void;
  resetDemoData: () => void;
  // Lab governance
  registerLab: (payload: {
    name: string;
    accreditation_number: string;
    contact_email: string;
    contact_phone: string;
    branch_name: string;
    city: string;
  }) => void;
  updateLabStatus: (labId: string, status: LabStatus, reason: string) => void;
  assignLabAdmin: (labId: string, userId: string) => void;
  revokeLabAdmin: (labId: string, userId: string) => void;
  // User management
  updateUserStatus: (userId: string, status: UserStatus, reason: string) => { ok: boolean; error?: string };
  updateUserRole: (
    userId: string,
    role: UserRole,
    labId: string | null,
    reason: string,
  ) => { ok: boolean; error?: string };
  unlockUserAccount: (userId: string) => void;
  // Biomarker catalog
  upsertCatalogEntry: (entry: Omit<BiomarkerCatalogEntry, '_id' | 'updated_at'> & { _id?: string }) => {
    ok: boolean;
    error?: string;
  };
  deleteCatalogEntry: (entryId: string, reason: string) => void;
  mapUnmatchedToCatalog: (unmatchedId: string, targetCanonicalKey: string) => { ok: boolean; error?: string };
  dismissUnmatched: (unmatchedId: string) => void;
  // Support tickets
  replyAndResolveTicket: (ticketId: string, replyText: string, markResolved: boolean) => void;
  // Doctor Share emergency revoke
  revokeDoctorGrant: (grantId: string, reason: string) => void;
  // Broadcasts & Config
  sendBroadcast: (payload: {
    title: string;
    message: string;
    audience: BroadcastAnnouncement['audience'];
    severity: BroadcastAnnouncement['severity'];
  }) => void;
  savePlatformConfig: (next: PlatformConfig, reason: string) => void;
}

const AdminContext = createContext<AdminContextValue | null>(null);

export function AdminProvider({ children }: { children: React.ReactNode }) {
  const [session, setSession] = useState<AdminSession | null>(() => loadSession());
  const [state, setState] = useState<PersistedState>(() => loadPersistedState());
  const [telemetry] = useState<TelemetrySnapshot>(SEED_TELEMETRY);
  const [toasts, setToasts] = useState<ToastMessage[]>([]);

  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch {
      // ignore storage quota errors
    }
  }, [state]);

  useEffect(() => {
    try {
      if (session) {
        localStorage.setItem(SESSION_KEY, JSON.stringify(session));
      } else {
        localStorage.removeItem(SESSION_KEY);
      }
    } catch {
      // ignore
    }
  }, [session]);

  const dismissToast = useCallback((id: string) => {
    setToasts((prev) => prev.filter((t) => t.id !== id));
  }, []);

  const pushToast = useCallback(
    (title: string, description?: string, variant: ToastMessage['variant'] = 'success') => {
      const id = `toast_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`;
      setToasts((prev) => [...prev.slice(-3), { id, title, description, variant }]);
      window.setTimeout(() => {
        setToasts((prev) => prev.filter((t) => t.id !== id));
      }, 4200);
    },
    [],
  );

  // Helper to optionally mirror write actions to FastAPI when in live mode
  const syncLiveApi = useCallback(
    async (path: string, method: string, body?: unknown) => {
      if (!API_BASE || session?.mode !== 'live') return;
      try {
        await fetch(`${API_BASE}${path}`, {
          method,
          headers: {
            'Content-Type': 'application/json',
            Authorization: `Bearer ${session.token}`,
          },
          body: body ? JSON.stringify(body) : undefined,
        });
      } catch {
        // Non-blocking fallback
      }
    },
    [session],
  );

  const appendAudit = useCallback(
    (
      eventType: string,
      targetId: string,
      summary: string,
      reason?: string,
      metadata?: Record<string, unknown>,
    ): AuditLogEntry => {
      const actor = session?.admin;
      return {
        _id: `audit_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`,
        category: 'ADMIN_ACTION',
        event_type: eventType,
        actor_id: actor?._id ?? 'user_admin_001',
        actor_label: `${actor?.username ?? 'randinu_admin'} (System Admin)`,
        target_id: targetId,
        summary,
        ip_address: '192.248.12.10',
        reason,
        metadata,
        created_at: new Date().toISOString(),
      };
    },
    [session],
  );

  const signIn = useCallback(
    async (email: string, password: string): Promise<{ ok: boolean; error?: string }> => {
      const normalized = email.trim().toLowerCase();
      if (!normalized || !password.trim()) {
        return { ok: false, error: 'Please enter your administrator email and password.' };
      }

      // Attempt live FastAPI backend first if configured
      if (API_BASE) {
        try {
          const res = await fetch(`${API_BASE}/auth/login`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ email: normalized, password }),
          });
          if (res.ok) {
            const data = (await res.json()) as { access_token: string; admin: AdminUser };
            const nextSession: AdminSession = {
              admin: data.admin,
              token: data.access_token,
              mode: 'live',
              signed_in_at: new Date().toISOString(),
            };
            setSession(nextSession);
            pushToast('Signed in (Live FastAPI)', `Connected as ${data.admin.full_name}`, 'success');
            return { ok: true };
          }
          if (res.status === 401 || res.status === 403) {
            const err = (await res.json().catch(() => ({}))) as { detail?: string };
            return { ok: false, error: err.detail || 'Invalid System Admin credentials.' };
          }
        } catch {
          // Backend not running locally — gracefully fall through to Demo Mode check
        }
      }

      // Demo Mode RBAC check
      const matched = state.users.find(
        (u) => u.email.toLowerCase() === normalized || u.username.toLowerCase() === normalized,
      );
      if (!matched) {
        return {
          ok: false,
          error: 'Account not found. Try admin@biolens.lk with password "admin123" in Demo Mode.',
        };
      }
      if (matched.role !== 'system_admin') {
        return {
          ok: false,
          error: `Access denied: role "${matched.role}" is not authorized. Only system_admin accounts may sign in.`,
        };
      }
      if (matched.status !== 'active') {
        return { ok: false, error: 'This administrator account is currently disabled.' };
      }

      const demoSession: AdminSession = {
        admin: matched,
        token: `demo_jwt_${Date.now()}`,
        mode: 'demo',
        signed_in_at: new Date().toISOString(),
      };
      setSession(demoSession);
      pushToast('Signed in (Demo Mode)', `Welcome back, ${matched.full_name}`, 'success');
      return { ok: true };
    },
    [state.users, pushToast],
  );

  const signOut = useCallback(() => {
    setSession(null);
    pushToast('Signed out', 'Your admin session has been closed.', 'info');
  }, [pushToast]);

  const resetDemoData = useCallback(() => {
    localStorage.removeItem(STORAGE_KEY);
    setState(DEFAULT_STATE);
    pushToast('Demo dataset restored', 'All 15-collection sample records have been reset.', 'info');
  }, [pushToast]);

  // --- Lab Governance ---
  const registerLab = useCallback(
    (payload: {
      name: string;
      accreditation_number: string;
      contact_email: string;
      contact_phone: string;
      branch_name: string;
      city: string;
    }) => {
      const id = `lab_${Date.now().toString(36)}`;
      const newLab: PartnerLab = {
        _id: id,
        name: payload.name.trim(),
        accreditation_number: payload.accreditation_number.trim().toUpperCase(),
        status: 'pending',
        contact_email: payload.contact_email.trim(),
        contact_phone: payload.contact_phone.trim(),
        branches: [
          {
            branch_name: payload.branch_name.trim() || 'Main Laboratory',
            city: payload.city.trim() || 'Colombo',
            phone: payload.contact_phone.trim(),
          },
        ],
        assigned_lab_admin_ids: [],
        created_at: new Date().toISOString(),
        verified_at: null,
        suspension_reason: null,
      };
      const audit = appendAudit(
        'LAB_REGISTERED',
        id,
        `Registered partner lab ${newLab.name} (${newLab.accreditation_number}) as pending review`,
        undefined,
        { accreditation_number: newLab.accreditation_number },
      );
      setState((prev) => ({
        ...prev,
        labs: [newLab, ...prev.labs],
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi('/labs', 'POST', newLab);
      pushToast('Partner lab registered', `${newLab.name} added to verification queue.`);
    },
    [appendAudit, pushToast, syncLiveApi],
  );

  const updateLabStatus = useCallback(
    (labId: string, status: LabStatus, reason: string) => {
      const target = state.labs.find((l) => l._id === labId);
      if (!target) return;

      const eventMap: Record<LabStatus, string> = {
        verified: 'LAB_APPROVED',
        suspended: 'LAB_SUSPENDED',
        pending: 'LAB_MOVED_TO_PENDING',
      };

      const audit = appendAudit(
        eventMap[status],
        labId,
        `Changed ${target.name} status from ${target.status} to ${status}`,
        reason,
        { previous_status: target.status, new_status: status },
      );

      setState((prev) => ({
        ...prev,
        labs: prev.labs.map((l) =>
          l._id === labId
            ? {
                ...l,
                status,
                verified_at: status === 'verified' ? new Date().toISOString() : l.verified_at,
                suspension_reason: status === 'suspended' ? reason : null,
              }
            : l,
        ),
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi(`/labs/${labId}/status`, 'PATCH', { status, reason });
      pushToast(
        status === 'verified' ? 'Laboratory verified' : status === 'suspended' ? 'Laboratory suspended' : 'Lab status updated',
        `${target.name} is now ${status}.`,
        status === 'suspended' ? 'info' : 'success',
      );
    },
    [state.labs, appendAudit, pushToast, syncLiveApi],
  );

  const assignLabAdmin = useCallback(
    (labId: string, userId: string) => {
      const lab = state.labs.find((l) => l._id === labId);
      const user = state.users.find((u) => u._id === userId);
      if (!lab || !user) return;

      const audit = appendAudit(
        'LAB_ADMIN_ASSIGNED',
        labId,
        `Assigned @${user.username} as Lab Admin for ${lab.name}`,
        undefined,
        { user_id: userId, lab_id: labId },
      );

      setState((prev) => ({
        ...prev,
        labs: prev.labs.map((l) =>
          l._id === labId
            ? {
                ...l,
                assigned_lab_admin_ids: Array.from(new Set([...l.assigned_lab_admin_ids, userId])),
              }
            : l,
        ),
        users: prev.users.map((u) => (u._id === userId ? { ...u, role: 'lab_admin', lab_id: labId } : u)),
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi(`/labs/${labId}/admins`, 'POST', { user_id: userId });
      pushToast('Lab Admin assigned', `@${user.username} linked to ${lab.name}.`);
    },
    [state.labs, state.users, appendAudit, pushToast, syncLiveApi],
  );

  const revokeLabAdmin = useCallback(
    (labId: string, userId: string) => {
      const lab = state.labs.find((l) => l._id === labId);
      const user = state.users.find((u) => u._id === userId);
      if (!lab || !user) return;

      const audit = appendAudit(
        'LAB_ADMIN_REVOKED',
        labId,
        `Revoked Lab Admin assignment of @${user.username} from ${lab.name}`,
        undefined,
        { user_id: userId, lab_id: labId },
      );

      setState((prev) => ({
        ...prev,
        labs: prev.labs.map((l) =>
          l._id === labId
            ? {
                ...l,
                assigned_lab_admin_ids: l.assigned_lab_admin_ids.filter((id) => id !== userId),
              }
            : l,
        ),
        users: prev.users.map((u) => (u._id === userId ? { ...u, lab_id: null } : u)),
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi(`/labs/${labId}/admins/${userId}`, 'DELETE');
      pushToast('Lab Admin revoked', `@${user.username} unlinked from ${lab.name}.`, 'info');
    },
    [state.labs, state.users, appendAudit, pushToast, syncLiveApi],
  );

  // --- User & Role Management ---
  const updateUserStatus = useCallback(
    (userId: string, status: UserStatus, reason: string): { ok: boolean; error?: string } => {
      const target = state.users.find((u) => u._id === userId);
      if (!target) return { ok: false, error: 'User not found.' };

      // Self-lockout & last-admin guardrails
      if (session?.admin._id === userId && status === 'disabled') {
        pushToast('Action blocked (Self-Lockout Guard)', 'You cannot disable your own active admin account.', 'error');
        return { ok: false, error: 'Cannot disable your own account.' };
      }
      const activeAdmins = state.users.filter((u) => u.role === 'system_admin' && u.status === 'active');
      if (target.role === 'system_admin' && status === 'disabled' && activeAdmins.length <= 1) {
        pushToast('Action blocked', 'At least one active system_admin account must remain.', 'error');
        return { ok: false, error: 'Cannot disable the last active system_admin.' };
      }

      const audit = appendAudit(
        status === 'disabled' ? 'USER_DISABLED' : 'USER_REACTIVATED',
        userId,
        `Updated @${target.username} account status to ${status}`,
        reason,
        { previous_status: target.status, new_status: status },
      );

      setState((prev) => ({
        ...prev,
        users: prev.users.map((u) => (u._id === userId ? { ...u, status } : u)),
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi(`/users/${userId}/status`, 'PATCH', { status, reason });
      pushToast(
        status === 'disabled' ? 'Account disabled' : 'Account reactivated',
        `@${target.username} is now ${status}.`,
        status === 'disabled' ? 'info' : 'success',
      );
      return { ok: true };
    },
    [state.users, session, appendAudit, pushToast, syncLiveApi],
  );

  const updateUserRole = useCallback(
    (
      userId: string,
      role: UserRole,
      labId: string | null,
      reason: string,
    ): { ok: boolean; error?: string } => {
      const target = state.users.find((u) => u._id === userId);
      if (!target) return { ok: false, error: 'User not found.' };

      if (session?.admin._id === userId && role !== 'system_admin') {
        pushToast('Action blocked (Self-Lockout Guard)', 'You cannot demote your own system_admin role.', 'error');
        return { ok: false, error: 'Cannot demote your own account.' };
      }
      const activeAdmins = state.users.filter((u) => u.role === 'system_admin' && u.status === 'active');
      if (target.role === 'system_admin' && role !== 'system_admin' && activeAdmins.length <= 1) {
        pushToast('Action blocked', 'At least one active system_admin must remain.', 'error');
        return { ok: false, error: 'Cannot demote the last active system_admin.' };
      }

      const resolvedLabId = role === 'lab_admin' ? labId : null;
      const audit = appendAudit(
        'USER_ROLE_CHANGED',
        userId,
        `Changed @${target.username} role from ${target.role} to ${role}`,
        reason,
        { previous_role: target.role, new_role: role, lab_id: resolvedLabId },
      );

      setState((prev) => ({
        ...prev,
        users: prev.users.map((u) => (u._id === userId ? { ...u, role, lab_id: resolvedLabId } : u)),
        labs: prev.labs.map((l) => {
          const withoutUser = l.assigned_lab_admin_ids.filter((id) => id !== userId);
          if (resolvedLabId && l._id === resolvedLabId) {
            return { ...l, assigned_lab_admin_ids: Array.from(new Set([...withoutUser, userId])) };
          }
          return { ...l, assigned_lab_admin_ids: withoutUser };
        }),
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi(`/users/${userId}/role`, 'PATCH', { role, lab_id: resolvedLabId, reason });
      pushToast('User role updated', `@${target.username} is now ${role}.`);
      return { ok: true };
    },
    [state.users, session, appendAudit, pushToast, syncLiveApi],
  );

  const unlockUserAccount = useCallback(
    (userId: string) => {
      const target = state.users.find((u) => u._id === userId);
      if (!target) return;
      const audit = appendAudit(
        'USER_UNLOCKED',
        userId,
        `Cleared security lockout and reset failed login counter for @${target.username}`,
      );
      setState((prev) => ({
        ...prev,
        users: prev.users.map((u) =>
          u._id === userId ? { ...u, is_locked: false, failed_login_attempts: 0 } : u,
        ),
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi(`/users/${userId}/unlock`, 'POST');
      pushToast('Account unlocked', `@${target.username} can now sign in again.`);
    },
    [state.users, appendAudit, pushToast, syncLiveApi],
  );

  // --- Biomarker Catalog ---
  const upsertCatalogEntry = useCallback(
    (
      entry: Omit<BiomarkerCatalogEntry, '_id' | 'updated_at'> & { _id?: string },
    ): { ok: boolean; error?: string } => {
      const normalizedKey = entry.canonical_key.trim().toLowerCase().replace(/\s+/g, '_');
      if (!normalizedKey || !entry.display_name.trim() || !entry.loinc_code.trim()) {
        return { ok: false, error: 'Canonical key, display name, and LOINC code are required.' };
      }

      // Check canonical key collision
      const keyConflict = state.catalog.find(
        (c) => c.canonical_key.toLowerCase() === normalizedKey && c._id !== entry._id,
      );
      if (keyConflict) {
        return { ok: false, error: `Canonical key "${normalizedKey}" already exists.` };
      }

      // Check synonym collision across entire catalog
      const incomingSyns = entry.synonyms.map((s) => s.trim()).filter(Boolean);
      for (const syn of incomingSyns) {
        const synLower = syn.toLowerCase();
        const owner = state.catalog.find(
          (c) => c._id !== entry._id && c.synonyms.some((existing) => existing.toLowerCase() === synLower),
        );
        if (owner) {
          return {
            ok: false,
            error: `Synonym conflict: "${syn}" is already mapped to ${owner.display_name} (${owner.canonical_key}).`,
          };
        }
      }

      const now = new Date().toISOString();
      const isEdit = Boolean(entry._id);
      const id = entry._id ?? `cat_${Date.now().toString(36)}`;
      const saved: BiomarkerCatalogEntry = {
        ...entry,
        _id: id,
        canonical_key: normalizedKey,
        synonyms: Array.from(new Set(incomingSyns)),
        updated_at: now,
      };

      const audit = appendAudit(
        isEdit ? 'CATALOG_BIOMARKER_UPDATED' : 'CATALOG_BIOMARKER_CREATED',
        id,
        `${isEdit ? 'Updated' : 'Created'} biomarker ${saved.display_name} (${saved.canonical_key}, LOINC ${saved.loinc_code})`,
        undefined,
        { synonyms_count: saved.synonyms.length },
      );

      setState((prev) => ({
        ...prev,
        catalog: isEdit
          ? prev.catalog.map((c) => (c._id === id ? saved : c))
          : [saved, ...prev.catalog],
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi(isEdit ? `/catalog/${id}` : '/catalog', isEdit ? 'PUT' : 'POST', saved);
      pushToast(
        isEdit ? 'Biomarker updated' : 'Biomarker added',
        `${saved.display_name} (${saved.synonyms.length} synonyms) saved to biomarker_catalog.`,
      );
      return { ok: true };
    },
    [state.catalog, appendAudit, pushToast, syncLiveApi],
  );

  const deleteCatalogEntry = useCallback(
    (entryId: string, reason: string) => {
      const target = state.catalog.find((c) => c._id === entryId);
      if (!target) return;
      const audit = appendAudit(
        'CATALOG_BIOMARKER_DELETED',
        entryId,
        `Removed ${target.display_name} (${target.canonical_key}) from biomarker_catalog`,
        reason,
      );
      setState((prev) => ({
        ...prev,
        catalog: prev.catalog.filter((c) => c._id !== entryId),
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi(`/catalog/${entryId}`, 'DELETE', { reason });
      pushToast('Biomarker removed', `${target.display_name} deleted from dictionary.`, 'info');
    },
    [state.catalog, appendAudit, pushToast, syncLiveApi],
  );

  const mapUnmatchedToCatalog = useCallback(
    (unmatchedId: string, targetCanonicalKey: string): { ok: boolean; error?: string } => {
      const raw = state.unmatched.find((u) => u._id === unmatchedId);
      const target = state.catalog.find((c) => c.canonical_key === targetCanonicalKey);
      if (!raw || !target) return { ok: false, error: 'Target biomarker not found.' };

      const alreadyOwned = state.catalog.find((c) =>
        c.synonyms.some((s) => s.toLowerCase() === raw.raw_name.toLowerCase()),
      );
      if (alreadyOwned) {
        return {
          ok: false,
          error: `"${raw.raw_name}" is already registered under ${alreadyOwned.display_name}.`,
        };
      }

      const audit = appendAudit(
        'CATALOG_SYNONYM_MAPPED',
        target._id,
        `Mapped unmatched OCR label "${raw.raw_name}" (${raw.occurrences} occurrences) → ${target.canonical_key}`,
        undefined,
        { raw_name: raw.raw_name, canonical_key: target.canonical_key },
      );

      setState((prev) => ({
        ...prev,
        catalog: prev.catalog.map((c) =>
          c._id === target._id
            ? { ...c, synonyms: [...c.synonyms, raw.raw_name], updated_at: new Date().toISOString() }
            : c,
        ),
        unmatched: prev.unmatched.filter((u) => u._id !== unmatchedId),
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi(`/catalog/${target._id}/synonyms`, 'POST', { synonym: raw.raw_name });
      pushToast('Synonym mapped in 1 click', `"${raw.raw_name}" added to ${target.display_name}.`);
      return { ok: true };
    },
    [state.unmatched, state.catalog, appendAudit, pushToast, syncLiveApi],
  );

  const dismissUnmatched = useCallback(
    (unmatchedId: string) => {
      const raw = state.unmatched.find((u) => u._id === unmatchedId);
      setState((prev) => ({
        ...prev,
        unmatched: prev.unmatched.filter((u) => u._id !== unmatchedId),
      }));
      if (raw) {
        pushToast('Item dismissed', `Removed "${raw.raw_name}" from unmatched OCR queue.`, 'info');
      }
    },
    [state.unmatched, pushToast],
  );

  // --- Support Tickets ---
  const replyAndResolveTicket = useCallback(
    (ticketId: string, replyText: string, markResolved: boolean) => {
      const ticket = state.tickets.find((t) => t._id === ticketId);
      if (!ticket) return;

      const now = new Date().toISOString();
      const adminId = session?.admin._id ?? 'user_admin_001';
      const audit = appendAudit(
        markResolved ? 'TICKET_RESOLVED' : 'TICKET_REPLIED',
        ticketId,
        `${markResolved ? 'Resolved' : 'Replied to'} ${ticket.ticket_code} for @${ticket.username} & pushed in-app notification`,
        undefined,
        { ticket_code: ticket.ticket_code, is_resolved: markResolved },
      );

      setState((prev) => ({
        ...prev,
        tickets: prev.tickets.map((t) =>
          t._id === ticketId
            ? {
                ...t,
                admin_reply: replyText.trim(),
                responded_by_admin_id: adminId,
                responded_at: now,
                is_resolved: markResolved,
              }
            : t,
        ),
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi(`/support-tickets/${ticketId}/reply`, 'POST', {
        admin_reply: replyText.trim(),
        is_resolved: markResolved,
      });
      pushToast(
        markResolved ? 'Ticket resolved & user notified' : 'Reply sent to user',
        `${ticket.ticket_code} updated and notification pushed to Mobile & Web App.`,
      );
    },
    [state.tickets, session, appendAudit, pushToast, syncLiveApi],
  );

  // --- Doctor Share Emergency Revoke ---
  const revokeDoctorGrant = useCallback(
    (grantId: string, reason: string) => {
      const grant = state.grants.find((g) => g._id === grantId);
      if (!grant) return;

      const audit = appendAudit(
        'DOCTOR_GRANT_EMERGENCY_REVOKED',
        grantId,
        `Emergency-revoked Doctor Share pass ${grant.pass_code} (${grant.profile_id})`,
        reason,
        { pass_code: grant.pass_code, access_token_hash_preview: grant.access_token_hash_preview },
      );

      setState((prev) => ({
        ...prev,
        grants: prev.grants.map((g) =>
          g._id === grantId ? { ...g, is_revoked: true, revoked_by_admin: true } : g,
        ),
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi(`/doctor-grants/${grantId}/revoke`, 'POST', { reason });
      pushToast('Doctor Share pass revoked', `Pass ${grant.pass_code} is immediately invalidated.`, 'info');
    },
    [state.grants, appendAudit, pushToast, syncLiveApi],
  );

  // --- Broadcasts & Config ---
  const sendBroadcast = useCallback(
    (payload: {
      title: string;
      message: string;
      audience: BroadcastAnnouncement['audience'];
      severity: BroadcastAnnouncement['severity'];
    }) => {
      const counts = {
        all_users: 1248,
        patients: 1230,
        lab_admins: 18,
      };
      const item: BroadcastAnnouncement = {
        _id: `bcast_${Date.now().toString(36)}`,
        title: payload.title.trim(),
        message: payload.message.trim(),
        audience: payload.audience,
        severity: payload.severity,
        sent_by_admin_id: session?.admin._id ?? 'user_admin_001',
        recipient_count: counts[payload.audience],
        created_at: new Date().toISOString(),
      };
      const audit = appendAudit(
        'BROADCAST_DISPATCHED',
        item._id,
        `Dispatched "${item.title}" to ${item.audience} (${item.recipient_count} recipients)`,
        undefined,
        { audience: item.audience, severity: item.severity },
      );
      setState((prev) => ({
        ...prev,
        broadcasts: [item, ...prev.broadcasts],
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi('/broadcasts', 'POST', item);
      pushToast('Broadcast dispatched', `Delivered to ${item.recipient_count} users via notifications.`);
    },
    [session, appendAudit, pushToast, syncLiveApi],
  );

  const savePlatformConfig = useCallback(
    (next: PlatformConfig, reason: string) => {
      const updated: PlatformConfig = { ...next, updated_at: new Date().toISOString() };
      const audit = appendAudit(
        'PLATFORM_CONFIG_UPDATED',
        'platform_config',
        `Updated platform settings (Maintenance=${updated.maintenance_mode ? 'ON' : 'OFF'}, AI=${updated.ai_enrichment_enabled ? 'ON' : 'PAUSED'}, MaxShare=${updated.max_doctor_share_days}d)`,
        reason,
        { ...updated },
      );
      setState((prev) => ({
        ...prev,
        config: updated,
        auditLogs: [audit, ...prev.auditLogs],
      }));
      void syncLiveApi('/config', 'PUT', { config: updated, reason });
      pushToast('Platform settings saved', 'Configuration updated and recorded in audit_logs.');
    },
    [appendAudit, pushToast, syncLiveApi],
  );

  return (
    <AdminContext.Provider
      value={{
        session,
        apiMode: session?.mode ?? (API_BASE ? 'live' : 'demo'),
        users: state.users,
        labs: state.labs,
        deliveries: state.deliveries,
        catalog: state.catalog,
        unmatched: state.unmatched,
        tickets: state.tickets,
        auditLogs: state.auditLogs,
        grants: state.grants,
        broadcasts: state.broadcasts,
        config: state.config,
        telemetry,
        toasts,
        dismissToast,
        pushToast,
        signIn,
        signOut,
        resetDemoData,
        registerLab,
        updateLabStatus,
        assignLabAdmin,
        revokeLabAdmin,
        updateUserStatus,
        updateUserRole,
        unlockUserAccount,
        upsertCatalogEntry,
        deleteCatalogEntry,
        mapUnmatchedToCatalog,
        dismissUnmatched,
        replyAndResolveTicket,
        revokeDoctorGrant,
        sendBroadcast,
        savePlatformConfig,
      }}
    >
      {children}
    </AdminContext.Provider>
  );
}

export function useAdmin() {
  const ctx = useContext(AdminContext);
  if (!ctx) throw new Error('useAdmin must be used within AdminProvider');
  return ctx;
}
