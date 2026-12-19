import React, { useMemo, useState } from 'react';
import {
  Building2,
  CheckCircle2,
  MapPin,
  Plus,
  Search,
  Send,
  ShieldBan,
  UserPlus,
  X,
} from 'lucide-react';
import { useAdmin } from '../context/AdminContext';
import {
  Badge,
  ConfirmAuditModal,
  PageHeader,
  SlideOverDrawer,
  formatRelativeDate,
} from '../components/ui/SharedUI';
import type { LabStatus, PartnerLab } from '../types/admin';

export function LabsPage() {
  const {
    labs,
    users,
    deliveries,
    registerLab,
    updateLabStatus,
    assignLabAdmin,
    revokeLabAdmin,
  } = useAdmin();

  const [statusFilter, setStatusFilter] = useState<'all' | LabStatus>('all');
  const [search, setSearch] = useState('');
  const [selectedLabId, setSelectedLabId] = useState<string | null>(null);
  const [showAddModal, setShowAddModal] = useState(false);
  const [candidateAdminId, setCandidateAdminId] = useState('');

  const [confirmState, setConfirmState] = useState<{
    open: boolean;
    title: string;
    description: string;
    confirmLabel: string;
    tone: 'danger' | 'primary' | 'warning';
    onConfirm: (reason: string) => void;
  } | null>(null);

  const [form, setForm] = useState({
    name: '',
    accreditation_number: '',
    contact_email: '',
    contact_phone: '',
    branch_name: '',
    city: '',
  });

  const filteredLabs = useMemo(() => {
    const q = search.trim().toLowerCase();
    return labs.filter((l) => {
      if (statusFilter !== 'all' && l.status !== statusFilter) return false;
      if (!q) return true;
      return (
        l.name.toLowerCase().includes(q) ||
        l.accreditation_number.toLowerCase().includes(q) ||
        l.contact_email.toLowerCase().includes(q) ||
        l.branches.some((b) => b.city.toLowerCase().includes(q))
      );
    });
  }, [labs, statusFilter, search]);

  const selectedLab: PartnerLab | null = labs.find((l) => l._id === selectedLabId) ?? null;
  const selectedDeliveries = useMemo(
    () => (selectedLab ? deliveries.filter((d) => d.lab_id === selectedLab._id) : []),
    [deliveries, selectedLab],
  );
  const eligibleAdmins = useMemo(() => {
    if (!selectedLab) return [];
    return users.filter(
      (u) =>
        u.role !== 'system_admin' &&
        u.status === 'active' &&
        !selectedLab.assigned_lab_admin_ids.includes(u._id),
    );
  }, [users, selectedLab]);

  const handleRegister = (e: React.FormEvent) => {
    e.preventDefault();
    if (!form.name.trim() || !form.accreditation_number.trim()) return;
    registerLab({
      name: form.name.trim(),
      accreditation_number: form.accreditation_number.trim(),
      contact_email: form.contact_email.trim() || 'lab@partner.lk',
      contact_phone: form.contact_phone.trim() || '+94 11 000 0000',
      branch_name: form.branch_name.trim() || 'Main Diagnostic Center',
      city: form.city.trim() || 'Colombo',
    });
    setForm({
      name: '',
      accreditation_number: '',
      contact_email: '',
      contact_phone: '',
      branch_name: '',
      city: '',
    });
    setShowAddModal(false);
  };

  return (
    <div>
      <PageHeader
        title="Partner Lab Governance"
        subtitle="Verify accredited Sri Lankan diagnostic laboratories, assign Lab Admin accounts, and monitor direct Lab Delivered report provenance."
        action={
          <button
            onClick={() => setShowAddModal(true)}
            className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-[#1B5E20] hover:bg-[#144517] text-white text-sm font-bold shadow-sm cursor-pointer"
          >
            <Plus className="w-4 h-4" />
            Register Partner Lab
          </button>
        }
      />

      {/* Filter Bar */}
      <div className="bg-white rounded-2xl p-4 border border-[#E5E7EB] mb-5 flex flex-col lg:flex-row lg:items-center justify-between gap-3">
        <div className="flex items-center gap-2 flex-wrap">
          {(['all', 'pending', 'verified', 'suspended'] as const).map((tab) => {
            const count = tab === 'all' ? labs.length : labs.filter((l) => l.status === tab).length;
            return (
              <button
                key={tab}
                onClick={() => setStatusFilter(tab)}
                className={`px-3.5 py-2 rounded-xl text-xs font-bold capitalize cursor-pointer transition-colors ${
                  statusFilter === tab
                    ? 'bg-[#1B5E20] text-white'
                    : 'bg-[#F3F4F6] text-[#4B5563] hover:bg-[#E5E7EB]'
                }`}
              >
                {tab} ({count})
              </button>
            );
          })}
        </div>

        <div className="relative w-full lg:w-72">
          <Search className="w-4 h-4 text-[#9CA3AF] absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search lab, accreditation, city..."
            className="w-full pl-10 pr-3.5 py-2 rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] text-sm"
          />
        </div>
      </div>

      {/* Labs Table */}
      <div className="bg-white rounded-2xl border border-[#E5E7EB] overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="bg-[#F9FAF8] border-b border-[#E5E7EB] text-[11px] font-extrabold uppercase tracking-wider text-[#6B7280]">
                <th className="py-3.5 px-5">Laboratory</th>
                <th className="py-3.5 px-4">Accreditation No.</th>
                <th className="py-3.5 px-4">Branches</th>
                <th className="py-3.5 px-4">Lab Admins</th>
                <th className="py-3.5 px-4">Deliveries</th>
                <th className="py-3.5 px-4">Status</th>
                <th className="py-3.5 px-5 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#F3F4F6] text-sm">
              {filteredLabs.map((lab) => {
                const delivCount = deliveries.filter((d) => d.lab_id === lab._id).length;
                return (
                  <tr
                    key={lab._id}
                    onClick={() => setSelectedLabId(lab._id)}
                    className="hover:bg-[#F9FAFB] cursor-pointer transition-colors"
                  >
                    <td className="py-4 px-5">
                      <div className="flex items-center gap-3">
                        <div className="w-9 h-9 rounded-xl bg-[#E8F5E9] text-[#1B5E20] flex items-center justify-center shrink-0">
                          <Building2 className="w-4 h-4" />
                        </div>
                        <div>
                          <p className="font-bold text-[#111827]">{lab.name}</p>
                          <p className="text-xs text-[#6B7280]">{lab.contact_email}</p>
                        </div>
                      </div>
                    </td>
                    <td className="py-4 px-4 font-mono text-xs font-bold text-[#374151]">
                      {lab.accreditation_number}
                    </td>
                    <td className="py-4 px-4 text-xs text-[#4B5563]">
                      {lab.branches.length} branch{lab.branches.length === 1 ? '' : 'es'}
                    </td>
                    <td className="py-4 px-4 text-xs font-semibold text-[#374151]">
                      {lab.assigned_lab_admin_ids.length} assigned
                    </td>
                    <td className="py-4 px-4 text-xs font-semibold text-[#374151]">
                      {delivCount} pushed
                    </td>
                    <td className="py-4 px-4">
                      <Badge
                        variant={
                          lab.status === 'verified'
                            ? 'success'
                            : lab.status === 'pending'
                              ? 'warning'
                              : 'danger'
                        }
                      >
                        {lab.status.toUpperCase()}
                      </Badge>
                    </td>
                    <td className="py-4 px-5 text-right" onClick={(e) => e.stopPropagation()}>
                      <div className="inline-flex items-center gap-1.5">
                        {lab.status !== 'verified' && (
                          <button
                            onClick={() =>
                              setConfirmState({
                                open: true,
                                title: `Approve & Verify ${lab.name}?`,
                                description:
                                  'Verified labs can push Lab Delivered verified reports directly into patient accounts.',
                                confirmLabel: 'Approve Lab',
                                tone: 'primary',
                                onConfirm: (reason) => updateLabStatus(lab._id, 'verified', reason),
                              })
                            }
                            className="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg bg-[#E8F5E9] hover:bg-[#DCFCE7] text-[#1B5E20] text-xs font-bold cursor-pointer"
                          >
                            <CheckCircle2 className="w-3.5 h-3.5" />
                            Approve
                          </button>
                        )}
                        {lab.status !== 'suspended' && (
                          <button
                            onClick={() =>
                              setConfirmState({
                                open: true,
                                title: `Suspend ${lab.name}?`,
                                description:
                                  'Suspending immediately blocks this laboratory from pushing new reports until reinstated.',
                                confirmLabel: 'Suspend Lab',
                                tone: 'danger',
                                onConfirm: (reason) => updateLabStatus(lab._id, 'suspended', reason),
                              })
                            }
                            className="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg bg-[#FEE2E2] hover:bg-[#FECACA] text-[#DC2626] text-xs font-bold cursor-pointer"
                          >
                            <ShieldBan className="w-3.5 h-3.5" />
                            Suspend
                          </button>
                        )}
                      </div>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </div>

      {/* Lab Detail Drawer */}
      <SlideOverDrawer
        open={Boolean(selectedLab)}
        onClose={() => setSelectedLabId(null)}
        title={selectedLab?.name ?? ''}
        subtitle={selectedLab ? `${selectedLab._id} · ${selectedLab.accreditation_number}` : ''}
      >
        {selectedLab && (
          <div className="space-y-6">
            <div className="grid grid-cols-2 gap-3 text-xs p-4 rounded-2xl bg-[#F9FAFB] border border-[#E5E7EB]">
              <div>
                <p className="text-[#6B7280] font-bold uppercase text-[10px]">Status</p>
                <div className="mt-1">
                  <Badge
                    variant={
                      selectedLab.status === 'verified'
                        ? 'success'
                        : selectedLab.status === 'pending'
                          ? 'warning'
                          : 'danger'
                    }
                  >
                    {selectedLab.status.toUpperCase()}
                  </Badge>
                </div>
              </div>
              <div>
                <p className="text-[#6B7280] font-bold uppercase text-[10px]">Contact Phone</p>
                <p className="font-semibold text-[#111827] mt-1">{selectedLab.contact_phone}</p>
              </div>
              <div className="col-span-2">
                <p className="text-[#6B7280] font-bold uppercase text-[10px]">Official Email</p>
                <p className="font-semibold text-[#111827] mt-0.5">{selectedLab.contact_email}</p>
              </div>
              {selectedLab.suspension_reason && (
                <div className="col-span-2 p-2.5 rounded-xl bg-[#FEF2F2] text-[#991B1B] font-semibold">
                  Suspension Reason: {selectedLab.suspension_reason}
                </div>
              )}
            </div>

            {/* Branches */}
            <div>
              <h4 className="text-xs font-extrabold uppercase tracking-wider text-[#6B7280] mb-2 flex items-center gap-1.5">
                <MapPin className="w-3.5 h-3.5" />
                Branches ({selectedLab.branches.length})
              </h4>
              <div className="space-y-2">
                {selectedLab.branches.map((b, i) => (
                  <div
                    key={i}
                    className="p-3 rounded-xl border border-[#E5E7EB] flex items-center justify-between text-xs"
                  >
                    <div>
                      <p className="font-bold text-[#111827]">{b.branch_name}</p>
                      <p className="text-[#6B7280]">{b.city}</p>
                    </div>
                    <span className="font-mono text-[#374151]">{b.phone}</span>
                  </div>
                ))}
              </div>
            </div>

            {/* Assigned Lab Admins */}
            <div>
              <h4 className="text-xs font-extrabold uppercase tracking-wider text-[#6B7280] mb-2 flex items-center gap-1.5">
                <UserPlus className="w-3.5 h-3.5" />
                Assigned Lab Admins ({selectedLab.assigned_lab_admin_ids.length})
              </h4>
              <div className="space-y-2">
                {selectedLab.assigned_lab_admin_ids.map((uid) => {
                  const u = users.find((x) => x._id === uid);
                  return (
                    <div
                      key={uid}
                      className="p-3 rounded-xl border border-[#E5E7EB] flex items-center justify-between text-xs"
                    >
                      <div>
                        <p className="font-bold text-[#111827]">{u?.full_name ?? uid}</p>
                        <p className="font-mono text-[#6B7280]">@{u?.username ?? 'unknown'}</p>
                      </div>
                      <button
                        onClick={() => revokeLabAdmin(selectedLab._id, uid)}
                        className="px-2.5 py-1 rounded-lg bg-[#FEE2E2] hover:bg-[#FECACA] text-[#DC2626] font-bold cursor-pointer"
                      >
                        Revoke
                      </button>
                    </div>
                  );
                })}
                {selectedLab.assigned_lab_admin_ids.length === 0 && (
                  <p className="text-xs text-[#6B7280] p-3 rounded-xl border border-dashed border-[#D1D5DB]">
                    No Lab Admins assigned yet.
                  </p>
                )}
              </div>

              <div className="mt-3 flex gap-2">
                <select
                  value={candidateAdminId}
                  onChange={(e) => setCandidateAdminId(e.target.value)}
                  className="flex-1 rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3 py-2 text-xs font-semibold"
                >
                  <option value="">Assign account as Lab Admin...</option>
                  {eligibleAdmins.map((u) => (
                    <option key={u._id} value={u._id}>
                      {u.full_name} (@{u.username})
                    </option>
                  ))}
                </select>
                <button
                  disabled={!candidateAdminId}
                  onClick={() => {
                    assignLabAdmin(selectedLab._id, candidateAdminId);
                    setCandidateAdminId('');
                  }}
                  className="px-3.5 py-2 rounded-xl bg-[#1B5E20] hover:bg-[#144517] text-white text-xs font-bold disabled:opacity-40 cursor-pointer"
                >
                  Assign
                </button>
              </div>
            </div>

            {/* Lab Deliveries */}
            <div>
              <h4 className="text-xs font-extrabold uppercase tracking-wider text-[#6B7280] mb-2 flex items-center gap-1.5">
                <Send className="w-3.5 h-3.5" />
                Direct Deliveries ({selectedDeliveries.length})
              </h4>
              <div className="space-y-2">
                {selectedDeliveries.map((d) => (
                  <div
                    key={d._id}
                    className="p-3 rounded-xl bg-[#F9FAFB] border border-[#F3F4F6] flex items-center justify-between text-xs"
                  >
                    <div>
                      <p className="font-mono font-bold text-[#111827]">{d.external_lab_report_id}</p>
                      <p className="text-[11px] text-[#6B7280]">
                        Report: {d.report_id} · Profile: {d.target_profile_id}
                      </p>
                    </div>
                    <div className="text-right">
                      <Badge variant={d.status === 'delivered' ? 'success' : 'danger'}>
                        {d.status.toUpperCase()}
                      </Badge>
                      <p className="text-[10px] text-[#9CA3AF] mt-1 font-mono">
                        {formatRelativeDate(d.created_at)}
                      </p>
                    </div>
                  </div>
                ))}
                {selectedDeliveries.length === 0 && (
                  <p className="text-xs text-[#6B7280] p-3 rounded-xl border border-dashed border-[#D1D5DB]">
                    No Lab Delivered pushes recorded yet.
                  </p>
                )}
              </div>
            </div>
          </div>
        )}
      </SlideOverDrawer>

      {/* Register Partner Lab Modal */}
      {showAddModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/45 backdrop-blur-[2px]">
          <form
            onSubmit={handleRegister}
            className="w-full max-w-lg rounded-2xl bg-white border border-[#E5E7EB] p-6 shadow-2xl space-y-4"
          >
            <div className="flex items-center justify-between">
              <div>
                <h3 className="text-base font-extrabold text-[#111827]">Register Partner Lab</h3>
                <p className="text-xs text-[#6B7280]">Adds a pending partner laboratory to biolens.labs</p>
              </div>
              <button
                type="button"
                onClick={() => setShowAddModal(false)}
                className="p-1.5 rounded-lg hover:bg-[#F3F4F6] text-[#6B7280] cursor-pointer"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3.5">
              <div className="sm:col-span-2">
                <label className="block text-xs font-bold text-[#374151] mb-1">Laboratory Name *</label>
                <input
                  required
                  value={form.name}
                  onChange={(e) => setForm({ ...form, name: e.target.value })}
                  placeholder="Hemas Hospital Laboratories"
                  className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3 py-2 text-sm"
                />
              </div>
              <div>
                <label className="block text-xs font-bold text-[#374151] mb-1">Accreditation No. *</label>
                <input
                  required
                  value={form.accreditation_number}
                  onChange={(e) => setForm({ ...form, accreditation_number: e.target.value })}
                  placeholder="ISO-15189-LK-099"
                  className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3 py-2 text-sm font-mono"
                />
              </div>
              <div>
                <label className="block text-xs font-bold text-[#374151] mb-1">Contact Phone</label>
                <input
                  value={form.contact_phone}
                  onChange={(e) => setForm({ ...form, contact_phone: e.target.value })}
                  placeholder="+94 11 788 8888"
                  className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3 py-2 text-sm"
                />
              </div>
              <div className="sm:col-span-2">
                <label className="block text-xs font-bold text-[#374151] mb-1">Official Email</label>
                <input
                  type="email"
                  value={form.contact_email}
                  onChange={(e) => setForm({ ...form, contact_email: e.target.value })}
                  placeholder="diagnostics@hemas.lk"
                  className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3 py-2 text-sm"
                />
              </div>
              <div>
                <label className="block text-xs font-bold text-[#374151] mb-1">Primary Branch</label>
                <input
                  value={form.branch_name}
                  onChange={(e) => setForm({ ...form, branch_name: e.target.value })}
                  placeholder="Wattala Reference Lab"
                  className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3 py-2 text-sm"
                />
              </div>
              <div>
                <label className="block text-xs font-bold text-[#374151] mb-1">City</label>
                <input
                  value={form.city}
                  onChange={(e) => setForm({ ...form, city: e.target.value })}
                  placeholder="Colombo"
                  className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3 py-2 text-sm"
                />
              </div>
            </div>

            <div className="flex justify-end gap-2 pt-2">
              <button
                type="button"
                onClick={() => setShowAddModal(false)}
                className="px-4 py-2 rounded-xl border border-[#E5E7EB] text-xs font-bold text-[#374151] cursor-pointer"
              >
                Cancel
              </button>
              <button
                type="submit"
                className="px-4 py-2 rounded-xl bg-[#1B5E20] hover:bg-[#144517] text-white text-xs font-bold cursor-pointer"
              >
                Register Lab
              </button>
            </div>
          </form>
        </div>
      )}

      {confirmState && (
        <ConfirmAuditModal
          open={confirmState.open}
          onClose={() => setConfirmState(null)}
          onConfirm={(reason) => {
            confirmState.onConfirm(reason);
            setConfirmState(null);
          }}
          title={confirmState.title}
          description={confirmState.description}
          confirmLabel={confirmState.confirmLabel}
          tone={confirmState.tone}
        />
      )}
    </div>
  );
}
