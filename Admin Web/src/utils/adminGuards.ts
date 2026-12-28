/**
 * Pure domain validation & RBAC guardrails separated from React context state
 * so business rules can be unit-tested independently of the UI.
 */
import type {
  AdminUser,
  BiomarkerCatalogEntry,
  UserRole,
  UserStatus,
} from '../types/admin';

export interface ValidationResult {
  ok: boolean;
  error?: string;
}

/** Prevent an admin from disabling their own account or the last active system_admin. */
export function validateUserStatusChange(
  users: AdminUser[],
  currentAdminId: string | undefined,
  targetUserId: string,
  nextStatus: UserStatus,
): ValidationResult {
  const target = users.find((u) => u._id === targetUserId);
  if (!target) {
    return { ok: false, error: 'User not found.' };
  }
  if (currentAdminId === targetUserId && nextStatus === 'disabled') {
    return { ok: false, error: 'Cannot disable your own active admin account.' };
  }
  const activeAdmins = users.filter((u) => u.role === 'system_admin' && u.status === 'active');
  if (target.role === 'system_admin' && nextStatus === 'disabled' && activeAdmins.length <= 1) {
    return { ok: false, error: 'Cannot disable the last active system_admin.' };
  }
  return { ok: true };
}

/** Prevent an admin from demoting themselves or removing the last active system_admin. */
export function validateUserRoleChange(
  users: AdminUser[],
  currentAdminId: string | undefined,
  targetUserId: string,
  nextRole: UserRole,
  labId: string | null,
): ValidationResult {
  const target = users.find((u) => u._id === targetUserId);
  if (!target) {
    return { ok: false, error: 'User not found.' };
  }
  if (currentAdminId === targetUserId && nextRole !== 'system_admin') {
    return { ok: false, error: 'Cannot demote your own system_admin role.' };
  }
  const activeAdmins = users.filter((u) => u.role === 'system_admin' && u.status === 'active');
  if (target.role === 'system_admin' && nextRole !== 'system_admin' && activeAdmins.length <= 1) {
    return { ok: false, error: 'Cannot demote the last active system_admin.' };
  }
  if (nextRole === 'lab_admin' && !labId) {
    return { ok: false, error: 'A partner laboratory must be selected for lab_admin.' };
  }
  return { ok: true };
}

/** Validate canonical key uniqueness, reference bounds, and synonym collisions. */
export function validateCatalogUpsert(
  catalog: BiomarkerCatalogEntry[],
  entry: Omit<BiomarkerCatalogEntry, '_id' | 'updated_at'> & { _id?: string },
): ValidationResult & { normalizedKey?: string; cleanedSynonyms?: string[] } {
  const normalizedKey = entry.canonical_key.trim().toLowerCase().replace(/\s+/g, '_');
  if (!normalizedKey || !entry.display_name.trim() || !entry.loinc_code.trim()) {
    return { ok: false, error: 'Canonical key, display name, and LOINC code are required.' };
  }
  if (entry.ref_min !== null && entry.ref_max !== null && entry.ref_min > entry.ref_max) {
    return { ok: false, error: 'Reference minimum cannot exceed reference maximum.' };
  }

  const keyConflict = catalog.find(
    (item) => item.canonical_key.toLowerCase() === normalizedKey && item._id !== entry._id,
  );
  if (keyConflict) {
    return { ok: false, error: `Canonical key "${normalizedKey}" already exists.` };
  }

  const cleanedSynonyms = Array.from(
    new Set(entry.synonyms.map((s) => s.trim()).filter(Boolean)),
  );
  for (const syn of cleanedSynonyms) {
    const synLower = syn.toLowerCase();
    const owner = catalog.find(
      (item) =>
        item._id !== entry._id &&
        item.synonyms.some((existing) => existing.toLowerCase() === synLower),
    );
    if (owner) {
      return {
        ok: false,
        error: `Synonym conflict: "${syn}" is already mapped to ${owner.display_name} (${owner.canonical_key}).`,
      };
    }
  }

  return { ok: true, normalizedKey, cleanedSynonyms };
}
