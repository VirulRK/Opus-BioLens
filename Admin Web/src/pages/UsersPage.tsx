import { useMemo, useState } from 'react';
import {
  KeyRound,
  Lock,
  Search,
  ShieldAlert,
  ShieldCheck,
  Unlock,
  UserCheck,
  UserCog,
  UserX,
} from 'lucide-react';
import { useAdmin } from '../context/AdminContext';
import {
  Badge,
  ConfirmAuditModal,
  PageHeader,
  SlideOverDrawer,
  formatRelativeDate,
} from '../components/ui/SharedUI';
import type { AdminUser, UserRole, UserStatus } from '../types/admin';

export function UsersPage() {
  const { session, users, labs, updateUserStatus, updateUserRole, unlockUserAccount } = useAdmin();
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState<'all' | UserRole>('all');
  const [statusFilter, setStatusFilter] = useState<'all' | UserStatus | 'locked'>('all');
  const [selectedUserId, setSelectedUserId] = useState<string | null>(null);

  // Role edit drawer state
  const [editRole, setEditRole] = useState<UserRole>('patient');
  const [editLabId, setEditLabId] = useState<string>('');

  // Confirm modal state
  const [statusConfirm, setStatusConfirm] = useState<{
    user: AdminUser;
    nextStatus: UserStatus;
  } | null>(null);
  const [roleConfirm, setRoleConfirm] = useState<{
    user: AdminUser;
    nextRole: UserRole;
    labId: string | null;
  } | null>(null);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return users.filter((u) => {
      if (roleFilter !== 'all' && u.role !== roleFilter) return false;
      if (statusFilter === 'locked' && !u.is_locked) return false;
      if (statusFilter !== 'all' && statusFilter !== 'locked' && u.status !== statusFilter) return false;
      if (!q) return true;
      return (
        u.username.toLowerCase().includes(q) ||
        u.full_name.toLowerCase().includes(q) ||
        u.email.toLowerCase().includes(q)
      );
    });
  }, [users, search, roleFilter, statusFilter]);

  const selectedUser = users.find((u) => u._id === selectedUserId) ?? null;

  const openUserDrawer = (u: AdminUser) => {
    setSelectedUserId(u._id);
    setEditRole(u.role);
    setEditLabId(u.lab_id ?? '');
  };

  const getLabName = (labId: string | null) => {
    if (!labId) return '—';
    return labs.find((l) => l._id === labId)?.name ?? labId;
  };

  return (
    <div>
      <PageHeader
        title="User & Role Management"
        subtitle="Govern identities across Mobile App, User Web, Lab Admin Portal, and System Admin."
        action={
          <Badge variant="mint">
            <ShieldCheck className="w-3.5 h-3.5" />
            Metadata Only · Zero Patient Reports
          </Badge>
        }
      />

      {/* PDPA Guardrail Banner */}
      <div className="mb-5 p-4 rounded-2xl bg-[#F0FDF4] border border-[#BBF7D0] flex items-start gap-3">
        <ShieldCheck className="w-5 h-5 text-[#1B5E20] shrink-0 mt-0.5" />
        <div className="text-xs text-[#166534] leading-relaxed">
          <span className="font-extrabold">Sri Lanka PDPA Boundary Enforced:</span> System Admins can
          manage account status, roles, and login lockouts in <code className="font-mono font-bold">users</code>,
          but cannot inspect private <code className="font-mono font-bold">reports</code>,{' '}
          <code className="font-mono font-bold">biomarker_observations</code>, or{' '}
          <code className="font-mono font-bold">chat_sessions</code>. Self-disable and self-demotion are blocked.
        </div>
      </div>

      {/* Filters */}
      <div className="bg-white rounded-2xl p-4 border border-[#E5E7EB] mb-5 flex flex-col lg:flex-row lg:items-center justify-between gap-3">
        <div className="flex items-center gap-2 flex-wrap">
          {(['all', 'patient', 'lab_admin', 'system_admin'] as const).map((r) => (
            <button
              key={r}
              onClick={() => setRoleFilter(r)}
              className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-colors cursor-pointer ${
                roleFilter === r
                  ? 'bg-[#1B5E20] text-white'
                  : 'bg-[#F3F4F6] text-[#4B5563] hover:bg-[#E5E7EB]'
              }`}
            >
              {r === 'all' ? 'All Roles' : r}
            </button>
          ))}
          <span className="h-5 w-px bg-[#E5E7EB] mx-1 hidden sm:inline-block" />
          {(['all', 'active', 'disabled', 'locked'] as const).map((st) => (
            <button
              key={st}
              onClick={() => setStatusFilter(st)}
              className={`px-3 py-1.5 rounded-xl text-xs font-bold capitalize transition-colors cursor-pointer ${
                statusFilter === st
                  ? 'bg-[#111827] text-white'
                  : 'bg-[#F3F4F6] text-[#4B5563] hover:bg-[#E5E7EB]'
              }`}
            >
              {st}
            </button>
          ))}
        </div>

        <div className="relative w-full lg:w-72">
          <Search className="w-4 h-4 text-[#9CA3AF] absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search username, name, email..."
            className="w-full pl-10 pr-3.5 py-2 rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] text-sm focus:outline-none focus:ring-2 focus:ring-[#1B5E20]/25 focus:border-[#1B5E20]"
          />
        </div>
      </div>

      {/* Table */}
      <div className="bg-white rounded-2xl border border-[#E5E7EB] overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F9FAF8] border-b border-[#E5E7EB] text-[11px] font-extrabold uppercase tracking-wider text-[#6B7280]">
                <th className="py-3.5 px-5">User</th>
                <th className="py-3.5 px-4">Role</th>
                <th className="py-3.5 px-4">Linked Lab</th>
                <th className="py-3.5 px-4">Status</th>
                <th className="py-3.5 px-4">Security</th>
                <th className="py-3.5 px-4">Last Login</th>
                <th className="py-3.5 px-5 text-right">Quick Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#F3F4F6] text-sm">
              {filtered.map((u) => {
                const isSelf = session?.admin._id === u._id;
                return (
                  <tr
                    key={u._id}
                    onClick={() => openUserDrawer(u)}
                    className="hover:bg-[#F9FAFB] transition-colors cursor-pointer"
                  >
                    <td className="py-4 px-5">
                      <div className="flex items-center gap-3">
                        <div className="w-9 h-9 rounded-full bg-[#E8F5E9] text-[#1B5E20] font-extrabold text-xs flex items-center justify-center shrink-0">
                          {u.full_name
                            .split(' ')
                            .map((w) => w[0])
                            .join('')
                            .slice(0, 2)
                            .toUpperCase()}
                        </div>
                        <div>
                          <div className="flex items-center gap-1.5">
                            <p className="font-bold text-[#111827]">{u.full_name}</p>
                            {isSelf && <Badge variant="mint">You</Badge>}
                          </div>
                          <p className="text-xs text-[#6B7280]">
                            @{u.username} · {u.email}
                          </p>
                        </div>
                      </div>
                    </td>
                    <td className="py-4 px-4">
                      <Badge
                        variant={
                          u.role === 'system_admin'
                            ? 'purple'
                            : u.role === 'lab_admin'
                              ? 'info'
                              : 'neutral'
                        }
                      >
                        {u.role}
                      </Badge>
                    </td>
                    <td className="py-4 px-4 text-xs text-[#4B5563]">{getLabName(u.lab_id)}</td>
                    <td className="py-4 px-4">
                      <Badge variant={u.status === 'active' ? 'success' : 'danger'}>
                        {u.status.toUpperCase()}
                      </Badge>
                    </td>
                    <td className="py-4 px-4">
                      {u.is_locked ? (
                        <Badge variant="danger">
                          <Lock className="w-3 h-3" /> Locked ({u.failed_login_attempts} tries)
                        </Badge>
                      ) : (
                        <span className="text-xs text-[#6B7280]">OK ({u.failed_login_attempts} fails)</span>
                      )}
                    </td>
                    <td className="py-4 px-4 text-xs text-[#6B7280]">
                      {formatRelativeDate(u.last_login_at)}
                    </td>
                    <td className="py-4 px-5 text-right" onClick={(e) => e.stopPropagation()}>
                      <div className="inline-flex items-center gap-2">
                        {u.is_locked && (
                          <button
                            onClick={() => unlockUserAccount(u._id)}
                            className="px-3 py-1.5 rounded-lg bg-[#E0F2FE] hover:bg-[#BAE6FD] text-[#0369A1] text-xs font-bold inline-flex items-center gap-1 cursor-pointer"
                          >
                            <Unlock className="w-3.5 h-3.5" />
                            Unlock
                          </button>
                        )}
                        {u.status === 'active' ? (
                          <button
                            disabled={isSelf}
                            onClick={() => setStatusConfirm({ user: u, nextStatus: 'disabled' })}
                            className="px-3 py-1.5 rounded-lg bg-[#FEE2E2] hover:bg-[#FECACA] text-[#DC2626] text-xs font-bold cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed"
                          >
                            Disable
                          </button>
                        ) : (
                          <button
                            onClick={() => setStatusConfirm({ user: u, nextStatus: 'active' })}
                            className="px-3 py-1.5 rounded-lg bg-[#E8F5E9] hover:bg-[#D1FAE5] text-[#1B5E20] text-xs font-bold cursor-pointer"
                          >
                            Reactivate
                          </button>
                        )}
                      </div>
                    </td>
                  </tr>
                );
              })}
              {filtered.length === 0 && (
                <tr>
                  <td colSpan={7} className="py-10 text-center text-sm text-[#6B7280]">
                    No user accounts match your filter.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* User Metadata Drawer */}
      <SlideOverDrawer
        open={Boolean(selectedUser)}
        onClose={() => setSelectedUserId(null)}
        title={selectedUser?.full_name ?? ''}
        subtitle={selectedUser ? `@${selectedUser.username} · ${selectedUser._id}` : ''}
      >
        {selectedUser && (
          <div className="space-y-6">
            <div className="grid grid-cols-2 gap-3">
              <div className="p-3.5 rounded-xl bg-[#F9FAFB] border border-[#E5E7EB]">
                <p className="text-[11px] font-bold uppercase text-[#6B7280]">Account Status</p>
                <div className="mt-1">
                  <Badge variant={selectedUser.status === 'active' ? 'success' : 'danger'}>
                    {selectedUser.status.toUpperCase()}
                  </Badge>
                </div>
              </div>
              <div className="p-3.5 rounded-xl bg-[#F9FAFB] border border-[#E5E7EB]">
                <p className="text-[11px] font-bold uppercase text-[#6B7280]">Login Security</p>
                <p className="text-xs font-bold text-[#111827] mt-1">
                  {selectedUser.is_locked
                    ? `Locked (${selectedUser.failed_login_attempts} failed tries)`
                    : `${selectedUser.failed_login_attempts} failed tries`}
                </p>
              </div>
            </div>

            {selectedUser.is_locked && (
              <div className="p-4 rounded-2xl bg-[#FEF2F2] border border-[#FECACA] flex items-center justify-between gap-3">
                <div className="flex items-center gap-2.5 text-xs text-[#991B1B]">
                  <KeyRound className="w-4 h-4 shrink-0" />
                  <span>Account is currently locked by brute-force protection.</span>
                </div>
                <button
                  onClick={() => unlockUserAccount(selectedUser._id)}
                  className="px-3.5 py-1.5 rounded-xl bg-[#DC2626] hover:bg-[#B91C1C] text-white text-xs font-bold cursor-pointer shrink-0"
                >
                  Unlock Now
                </button>
              </div>
            )}

            {/* Role & Lab Assignment */}
            <div className="p-4 rounded-2xl border border-[#E5E7EB] space-y-3">
              <div className="flex items-center gap-2 text-xs font-extrabold uppercase tracking-wider text-[#374151]">
                <UserCog className="w-4 h-4 text-[#1B5E20]" />
                Role &amp; Lab Assignment
              </div>
              <div>
                <label className="block text-xs font-semibold text-[#4B5563] mb-1">Assigned Role</label>
                <select
                  value={editRole}
                  disabled={session?.admin._id === selectedUser._id}
                  onChange={(e) => setEditRole(e.target.value as UserRole)}
                  className="w-full rounded-xl border border-[#D1D5DB] px-3 py-2 text-sm bg-white disabled:opacity-50"
                >
                  <option value="patient">patient (Mobile &amp; User Web)</option>
                  <option value="lab_admin">lab_admin (Lab Admin Web Portal)</option>
                  <option value="system_admin">system_admin (System Governance)</option>
                </select>
              </div>

              {editRole === 'lab_admin' && (
                <div>
                  <label className="block text-xs font-semibold text-[#4B5563] mb-1">
                    Linked Partner Laboratory
                  </label>
                  <select
                    value={editLabId}
                    onChange={(e) => setEditLabId(e.target.value)}
                    className="w-full rounded-xl border border-[#D1D5DB] px-3 py-2 text-sm bg-white"
                  >
                    <option value="">Select partner lab...</option>
                    {labs.map((l) => (
                      <option key={l._id} value={l._id}>
                        {l.name} ({l.status})
                      </option>
                    ))}
                  </select>
                </div>
              )}

              <button
                disabled={
                  session?.admin._id === selectedUser._id ||
                  (editRole === selectedUser.role && (editRole !== 'lab_admin' || editLabId === (selectedUser.lab_id ?? '')))
                }
                onClick={() =>
                  setRoleConfirm({
                    user: selectedUser,
                    nextRole: editRole,
                    labId: editRole === 'lab_admin' ? editLabId || null : null,
                  })
                }
                className="w-full py-2.5 px-4 rounded-xl bg-[#1B5E20] hover:bg-[#144517] text-white text-xs font-bold transition-colors cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed"
              >
                Save Role Change (Audited)
              </button>
            </div>

            {/* Account Lifecycle */}
            <div className="p-4 rounded-2xl border border-[#E5E7EB] space-y-3">
              <div className="flex items-center gap-2 text-xs font-extrabold uppercase tracking-wider text-[#374151]">
                <ShieldAlert className="w-4 h-4 text-[#DC2626]" />
                Account Lifecycle Control
              </div>
              <p className="text-xs text-[#6B7280] leading-relaxed">
                Disabling an account immediately revokes API access across Mobile App, User Web, and portals
                while preserving medical &amp; compliance history.
              </p>
              {selectedUser.status === 'active' ? (
                <button
                  disabled={session?.admin._id === selectedUser._id}
                  onClick={() => setStatusConfirm({ user: selectedUser, nextStatus: 'disabled' })}
                  className="inline-flex items-center gap-2 px-4 py-2 rounded-xl bg-[#DC2626] hover:bg-[#B91C1C] text-white text-xs font-bold cursor-pointer disabled:opacity-40"
                >
                  <UserX className="w-4 h-4" />
                  Disable Account
                </button>
              ) : (
                <button
                  onClick={() => setStatusConfirm({ user: selectedUser, nextStatus: 'active' })}
                  className="inline-flex items-center gap-2 px-4 py-2 rounded-xl bg-[#1B5E20] hover:bg-[#144517] text-white text-xs font-bold cursor-pointer"
                >
                  <UserCheck className="w-4 h-4" />
                  Reactivate Account
                </button>
              )}
            </div>
          </div>
        )}
      </SlideOverDrawer>

      {/* Status Confirm Modal */}
      <ConfirmAuditModal
        open={Boolean(statusConfirm)}
        onClose={() => setStatusConfirm(null)}
        onConfirm={(reason) => {
          if (statusConfirm) {
            updateUserStatus(statusConfirm.user._id, statusConfirm.nextStatus, reason);
          }
        }}
        title={
          statusConfirm?.nextStatus === 'disabled'
            ? `Disable @${statusConfirm.user.username}?`
            : `Reactivate @${statusConfirm?.user.username}?`
        }
        description={
          statusConfirm?.nextStatus === 'disabled'
            ? 'This user will immediately be blocked from authenticating on all BioLens clients.'
            : 'This user will regain access according to their assigned role.'
        }
        confirmLabel={statusConfirm?.nextStatus === 'disabled' ? 'Disable Account' : 'Reactivate Account'}
        tone={statusConfirm?.nextStatus === 'disabled' ? 'danger' : 'primary'}
        requireReason={true}
      />

      {/* Role Confirm Modal */}
      <ConfirmAuditModal
        open={Boolean(roleConfirm)}
        onClose={() => setRoleConfirm(null)}
        onConfirm={(reason) => {
          if (roleConfirm) {
            updateUserRole(roleConfirm.user._id, roleConfirm.nextRole, roleConfirm.labId, reason);
          }
        }}
        title={`Change @${roleConfirm?.user.username} role to ${roleConfirm?.nextRole}?`}
        description="Role transitions modify RBAC authorization boundaries and are recorded permanently in audit_logs."
        confirmLabel="Confirm Role Update"
        tone="warning"
        requireReason={true}
      />
    </div>
  );
}
