import React, { createContext, useCallback, useContext, useEffect, useState } from 'react';
import { AdminApiError, adminApi, isLiveApiConfigured } from '../api/adminApi';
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
import {
  validateCatalogUpsert,
  validateUserRoleChange,
  validateUserStatusChange,
} from '../utils/adminGuards';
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
const TOAST_DURATION_MS = 4200;
const MAX_VISIBLE_TOASTS = 3;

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
      setToasts((prev) => [...prev.slice(-MAX_VISIBLE_TOASTS), { id, title, description, variant }]);
      window.setTimeout(() => {
        setToasts((prev) => prev.filter((t) => t.id !== id));
      }, TOAST_DURATION_MS);
    },
    [],
  );

  // Execute a live FastAPI mutation when in live mode and surface real server errors instead of swallowing them.
  const runLiveMutation = useCallback(
    async (actionLabel: string, requestFn: (token: string) => Promise<unknown>) => {
      if (!isLiveApiConfigured() || session?.mode !== 'live') return;
      try {
        await requestFn(session.token);
      } catch (err) {
        const message =
          err instanceof AdminApiError
            ? err.message
            : 'Unable to reach BioLens Admin API. Local preview updated only.';
        pushToast(`${actionLabel} sync failed`, message, 'error');
      }
    },
    [session, pushToast],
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
        actor_id: actor?._id ?? 'system_admin_local',
        actor_label: `${actor?.username ?? 'system_admin'} (System Admin)`,
        target_id: targetId,
        summary,
        ip_address: 'client-local',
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

      // Attempt live FastAPI backend first if VITE_API_BASE_URL is configured
      if (isLiveApiConfigured()) {
        try {
          const data = await adminApi.login(normalized, password);
          const nextSession: AdminSession = {
            admin: data.admin,
            token: data.access_token,
            mode: 'live',
            signed_in_at: new Date().toISOString(),
          };
          setSession(nextSession);

          // Hydrate live MongoDB collections immediately after authentication
          try {
            const live = await adminApi.fetchBootstrapData(data.access_token);
            setState((prev) => ({
              ...prev,
              users: live.users.length ? live.users : prev.users,
              labs: live.labs.length ? live.labs : prev.labs,
              catalog: live.catalog.length ? live.catalog : prev.catalog,
              tickets: live.tickets.length ? live.tickets : prev.tickets,
              auditLogs: live.auditLogs.length ? live.auditLogs : prev.auditLogs,
              grants: live.grants.length ? live.grants : prev.grants,
            }));
          } catch (loadErr) {
            const msg = loadErr instanceof Error ? loadErr.message : 'Failed to load live records.';
            pushToast('Partial live sync', msg, 'warning');
          }

          pushToast('Signed in (Live FastAPI)', `Connected as ${data.admin.full_name}`, 'success');
          return { ok: true };
        } catch (err) {
          if (err instanceof AdminApiError && (err.status === 401 || err.status === 403)) {
            return { ok: false, error: err.message };
          }
          // Network unreachable during local demo — gracefully fall back to Demo Mode
        }
      }

      // Demo Mode RBAC check
      const matched = state.users.find(
        (u) => u.email.toLowerCase() === normalized || u.username.toLowerCase() === normalized,
      );
      if (!matched) {
        return {
          ok: false,
          error: 'Administrator account not found in local demo dataset.',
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
      void runLiveMutation('Register lab', (token) =>
        adminApi.registerLab(token, {
          name: newLab.name,
          accreditation_number: newLab.accreditation_number,
          status: newLab.status,
          contact_email: newLab.contact_email,
          contact_phone: newLab.contact_phone,
          branches: newLab.branches,
        }),
      );
      pushToast('Partner lab registered', `${newLab.name} added to verification queue.`);
    },
    [appendAudit, pushToast, runLiveMutation],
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
      void runLiveMutation('Update lab status', (token) =>
        adminApi.updateLabStatus(token, labId, status, reason),
      );
      pushToast(
        status === 'verified' ? 'Laboratory verified' : status === 'suspended' ? 'Laboratory suspended' : 'Lab status updated',
        `${target.name} is now ${status}.`,
        status === 'suspended' ? 'info' : 'success',
      );
    },
    [state.labs, appendAudit, pushToast, runLiveMutation],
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
      void runLiveMutation('Assign lab admin', (token) =>
        adminApi.assignLabAdmin(token, labId, userId),
      );
      pushToast('Lab Admin assigned', `@${user.username} linked to ${lab.name}.`);
    },
    [state.labs, state.users, appendAudit, pushToast, runLiveMutation],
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
      void runLiveMutation('Revoke lab admin', (token) =>
        adminApi.revokeLabAdmin(token, labId, userId),
      );
      pushToast('Lab Admin revoked', `@${user.username} unlinked from ${lab.name}.`, 'info');
    },
    [state.labs, state.users, appendAudit, pushToast, runLiveMutation],
  );

  // --- User & Role Management ---
  const updateUserStatus = useCallback(
    (userId: string, status: UserStatus, reason: string): { ok: boolean; error?: string } => {
      const check = validateUserStatusChange(state.users, session?.admin._id, userId, status);
      if (!check.ok) {
        pushToast('Action blocked', check.error, 'error');
        return check;
      }
      const target = state.users.find((u) => u._id === userId)!;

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
      void runLiveMutation('Update user status', (token) =>
        adminApi.updateUserStatus(token, userId, status, reason),
      );
      pushToast(
        status === 'disabled' ? 'Account disabled' : 'Account reactivated',
        `@${target.username} is now ${status}.`,
        status === 'disabled' ? 'info' : 'success',
      );
      return { ok: true };
    },
    [state.users, session, appendAudit, pushToast, runLiveMutation],
  );

  const updateUserRole = useCallback(
    (
      userId: string,
      role: UserRole,
      labId: string | null,
      reason: string,
    ): { ok: boolean; error?: string } => {
      const check = validateUserRoleChange(state.users, session?.admin._id, userId, role, labId);
      if (!check.ok) {
        pushToast('Action blocked', check.error, 'error');
        return check;
      }
      const target = state.users.find((u) => u._id === userId)!;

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
      void runLiveMutation('Update user role', (token) =>
        adminApi.updateUserRole(token, userId, role, resolvedLabId, reason),
      );
      pushToast('User role updated', `@${target.username} is now ${role}.`);
      return { ok: true };
    },
    [state.users, session, appendAudit, pushToast, runLiveMutation],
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
      void runLiveMutation('Unlock user', (token) => adminApi.unlockUser(token, userId));
      pushToast('Account unlocked', `@${target.username} can now sign in again.`);
    },
    [state.users, appendAudit, pushToast, runLiveMutation],
  );

  // --- Biomarker Catalog ---
  const upsertCatalogEntry = useCallback(
    (
      entry: Omit<BiomarkerCatalogEntry, '_id' | 'updated_at'> & { _id?: string },
    ): { ok: boolean; error?: string } => {
      const validation = validateCatalogUpsert(state.catalog, entry);
      if (!validation.ok || !validation.normalizedKey) {
        return { ok: false, error: validation.error };
      }

      const now = new Date().toISOString();
      const isEdit = Boolean(entry._id);
      const id = entry._id ?? `cat_${Date.now().toString(36)}`;
      const saved: BiomarkerCatalogEntry = {
        ...entry,
        _id: id,
        canonical_key: validation.normalizedKey,
        synonyms: validation.cleanedSynonyms ?? [],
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
      const { _id: _omitId, updated_at: _omitUpdated, ...apiEntry } = saved;
      void runLiveMutation('Save biomarker', (token) => adminApi.upsertBiomarker(token, apiEntry));
      pushToast(
        isEdit ? 'Biomarker updated' : 'Biomarker added',
        `${saved.display_name} (${saved.synonyms.length} synonyms) saved to biomarker_catalog.`,
      );
      return { ok: true };
    },
    [state.catalog, appendAudit, pushToast, runLiveMutation],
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
      void runLiveMutation('Delete biomarker', (token) =>
        adminApi.deleteBiomarker(token, target.canonical_key, reason),
      );
      pushToast('Biomarker removed', `${target.display_name} deleted from dictionary.`, 'info');
    },
    [state.catalog, appendAudit, pushToast, runLiveMutation],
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
      void runLiveMutation('Map synonym', (token) =>
        adminApi.addBiomarkerSynonym(token, target.canonical_key, raw.raw_name),
      );
      pushToast('Synonym mapped in 1 click', `"${raw.raw_name}" added to ${target.display_name}.`);
      return { ok: true };
    },
    [state.unmatched, state.catalog, appendAudit, pushToast, runLiveMutation],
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
      void runLiveMutation('Reply ticket', (token) =>
        adminApi.replyTicket(token, ticketId, replyText.trim(), markResolved),
      );
      pushToast(
        markResolved ? 'Ticket resolved & user notified' : 'Reply sent to user',
        `${ticket.ticket_code} updated and notification pushed to Mobile & Web App.`,
      );
    },
    [state.tickets, session, appendAudit, pushToast, runLiveMutation],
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
      void runLiveMutation('Revoke grant', (token) =>
        adminApi.revokeDoctorGrant(token, grantId, reason),
      );
      pushToast('Doctor Share pass revoked', `Pass ${grant.pass_code} is immediately invalidated.`, 'info');
    },
    [state.grants, appendAudit, pushToast, runLiveMutation],
  );

  // --- Broadcasts & Config ---
  const sendBroadcast = useCallback(
    (payload: {
      title: string;
      message: string;
      audience: BroadcastAnnouncement['audience'];
      severity: BroadcastAnnouncement['severity'];
    }) => {
      const activeUsers = state.users.filter((u) => u.status === 'active');
      const recipientCount =
        payload.audience === 'patients'
          ? activeUsers.filter((u) => u.role === 'patient').length
          : payload.audience === 'lab_admins'
            ? activeUsers.filter((u) => u.role === 'lab_admin').length
            : activeUsers.length;
      const item: BroadcastAnnouncement = {
        _id: `bcast_${Date.now().toString(36)}`,
        title: payload.title.trim(),
        message: payload.message.trim(),
        audience: payload.audience,
        severity: payload.severity,
        sent_by_admin_id: session?.admin._id ?? 'system_admin_local',
        recipient_count: recipientCount,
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
      void runLiveMutation('Send broadcast', (token) => adminApi.sendBroadcast(token, payload));
      pushToast('Broadcast dispatched', `Delivered to ${item.recipient_count} active user(s) via notifications.`);
    },
    [state.users, session, appendAudit, pushToast, runLiveMutation],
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
      void runLiveMutation('Save platform config', (token) =>
        adminApi.savePlatformConfig(token, updated, reason),
      );
      pushToast('Platform settings saved', 'Configuration updated and recorded in audit_logs.');
    },
    [appendAudit, pushToast, runLiveMutation],
  );

  return (
    <AdminContext.Provider
      value={{
        session,
        apiMode: session?.mode ?? (isLiveApiConfigured() ? 'live' : 'demo'),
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
