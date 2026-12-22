import { useMemo, useState } from 'react';
import {
  Ban,
  Download,
  FileJson,
  FileSpreadsheet,
  KeyRound,
  QrCode,
  Search,
  ShieldAlert,
  ShieldCheck,
} from 'lucide-react';
import { useAdmin } from '../context/AdminContext';
import {
  Badge,
  ConfirmAuditModal,
  PageHeader,
  SlideOverDrawer,
  formatRelativeDate,
} from '../components/ui/SharedUI';
import type { AuditCategory, AuditLogEntry, TemporaryAccessGrant } from '../types/admin';

const AUDIT_CATEGORIES: ('ALL' | AuditCategory)[] = [
  'ALL',
  'ADMIN_ACTION',
  'DOCTOR_ACCESS',
  'FAMILY_ACCESS',
  'LAB_DELIVERY',
  'SYSTEM_SECURITY',
];

function triggerDownload(filename: string, content: string, mime: string) {
  const blob = new Blob([content], { type: mime });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}

export function CompliancePage() {
  const { auditLogs, grants, revokeDoctorGrant, pushToast } = useAdmin();
  const [tab, setTab] = useState<'audit' | 'grants'>('audit');
  const [category, setCategory] = useState<'ALL' | AuditCategory>('ALL');
  const [search, setSearch] = useState('');
  const [selectedLog, setSelectedLog] = useState<AuditLogEntry | null>(null);
  const [revokeTarget, setRevokeTarget] = useState<TemporaryAccessGrant | null>(null);

  const filteredLogs = useMemo(() => {
    const q = search.trim().toLowerCase();
    return auditLogs.filter((l) => {
      if (category !== 'ALL' && l.category !== category) return false;
      if (!q) return true;
      return (
        l.event_type.toLowerCase().includes(q) ||
        l.summary.toLowerCase().includes(q) ||
        l.actor_label.toLowerCase().includes(q) ||
        l.target_id.toLowerCase().includes(q)
      );
    });
  }, [auditLogs, category, search]);

  const exportCsv = () => {
    const headers = ['_id', 'created_at', 'category', 'event_type', 'actor_label', 'target_id', 'ip_address', 'summary', 'reason'];
    const rows = filteredLogs.map((l) =>
      [l._id, l.created_at, l.category, l.event_type, l.actor_label, l.target_id, l.ip_address, l.summary, l.reason ?? '']
        .map((val) => `"${String(val).replace(/"/g, '""')}"`)
        .join(','),
    );
    triggerDownload(
      `biolens_audit_logs_${new Date().toISOString().slice(0, 10)}.csv`,
      [headers.join(','), ...rows].join('\n'),
      'text/csv;charset=utf-8;',
    );
    pushToast('CSV exported', `Exported ${filteredLogs.length} audit log(s) as CSV.`, 'success');
  };

  const exportJson = () => {
    triggerDownload(
      `biolens_audit_logs_${new Date().toISOString().slice(0, 10)}.json`,
      JSON.stringify(filteredLogs, null, 2),
      'application/json',
    );
    pushToast('JSON exported', `Exported ${filteredLogs.length} audit log(s) as JSON.`, 'success');
  };

  const categoryVariant = (cat: AuditCategory) => {
    switch (cat) {
      case 'ADMIN_ACTION':
        return 'mint';
      case 'DOCTOR_ACCESS':
        return 'purple';
      case 'LAB_DELIVERY':
        return 'info';
      case 'FAMILY_ACCESS':
        return 'warning';
      case 'SYSTEM_SECURITY':
        return 'danger';
    }
  };

  return (
    <div>
      <PageHeader
        title="Compliance, Security & Audit Trail"
        subtitle="Inspect immutable write-only compliance logs across all 5 categories and monitor temporary Doctor Share QR sessions."
        action={
          tab === 'audit' ? (
            <div className="flex items-center gap-2">
              <button
                onClick={exportCsv}
                className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl border border-[#D1D5DB] bg-white hover:bg-[#F9FAFB] text-xs font-bold text-[#374151] cursor-pointer"
              >
                <FileSpreadsheet className="w-4 h-4 text-[#1B5E20]" />
                Export CSV
              </button>
              <button
                onClick={exportJson}
                className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl border border-[#D1D5DB] bg-white hover:bg-[#F9FAFB] text-xs font-bold text-[#374151] cursor-pointer"
              >
                <FileJson className="w-4 h-4 text-[#0284C7]" />
                Export JSON
              </button>
            </div>
          ) : undefined
        }
      />

      {/* Tabs */}
      <div className="flex items-center gap-2 mb-5">
        <button
          onClick={() => setTab('audit')}
          className={`px-4 py-2.5 rounded-xl text-sm font-bold inline-flex items-center gap-2 cursor-pointer transition-colors ${
            tab === 'audit'
              ? 'bg-[#1B5E20] text-white'
              : 'bg-white border border-[#E5E7EB] text-[#4B5563] hover:bg-[#F3F4F6]'
          }`}
        >
          <ShieldCheck className="w-4 h-4" />
          Audit Logs Explorer ({auditLogs.length})
        </button>
        <button
          onClick={() => setTab('grants')}
          className={`px-4 py-2.5 rounded-xl text-sm font-bold inline-flex items-center gap-2 cursor-pointer transition-colors ${
            tab === 'grants'
              ? 'bg-[#1B5E20] text-white'
              : 'bg-white border border-[#E5E7EB] text-[#4B5563] hover:bg-[#F3F4F6]'
          }`}
        >
          <QrCode className="w-4 h-4" />
          Doctor Share Passes ({grants.length})
        </button>
      </div>

      {tab === 'audit' ? (
        <>
          <div className="bg-white rounded-2xl p-4 border border-[#E5E7EB] mb-5 flex flex-col lg:flex-row lg:items-center justify-between gap-3">
            <div className="flex items-center gap-1.5 flex-wrap">
              {AUDIT_CATEGORIES.map((cat) => (
                <button
                  key={cat}
                  onClick={() => setCategory(cat)}
                  className={`px-3 py-1.5 rounded-xl text-xs font-bold cursor-pointer transition-colors ${
                    category === cat
                      ? 'bg-[#111827] text-white'
                      : 'bg-[#F3F4F6] text-[#4B5563] hover:bg-[#E5E7EB]'
                  }`}
                >
                  {cat}
                </button>
              ))}
            </div>
            <div className="relative w-full lg:w-72">
              <Search className="w-4 h-4 text-[#9CA3AF] absolute left-3.5 top-1/2 -translate-y-1/2" />
              <input
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="Search event, actor, target..."
                className="w-full pl-10 pr-3.5 py-2 rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] text-sm"
              />
            </div>
          </div>

          <div className="bg-white rounded-2xl border border-[#E5E7EB] overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse">
                <thead>
                  <tr className="bg-[#F9FAF8] border-b border-[#E5E7EB] text-[11px] font-extrabold uppercase tracking-wider text-[#6B7280]">
                    <th className="py-3.5 px-5">Timestamp</th>
                    <th className="py-3.5 px-4">Category</th>
                    <th className="py-3.5 px-4">Event Type</th>
                    <th className="py-3.5 px-4">Actor</th>
                    <th className="py-3.5 px-4">Summary</th>
                    <th className="py-3.5 px-5 text-right">Source IP</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#F3F4F6] text-sm">
                  {filteredLogs.map((log) => (
                    <tr
                      key={log._id}
                      onClick={() => setSelectedLog(log)}
                      className="hover:bg-[#F9FAFB] cursor-pointer transition-colors"
                    >
                      <td className="py-3.5 px-5 text-xs font-mono text-[#6B7280] whitespace-nowrap">
                        {formatRelativeDate(log.created_at)}
                      </td>
                      <td className="py-3.5 px-4">
                        <Badge variant={categoryVariant(log.category)}>{log.category}</Badge>
                      </td>
                      <td className="py-3.5 px-4 font-mono text-xs font-bold text-[#111827]">
                        {log.event_type}
                      </td>
                      <td className="py-3.5 px-4 text-xs text-[#374151]">{log.actor_label}</td>
                      <td className="py-3.5 px-4 text-xs text-[#4B5563] max-w-md truncate">
                        {log.summary}
                      </td>
                      <td className="py-3.5 px-5 text-right font-mono text-xs text-[#6B7280]">
                        {log.ip_address}
                      </td>
                    </tr>
                  ))}
                  {filteredLogs.length === 0 && (
                    <tr>
                      <td colSpan={6} className="py-10 text-center text-sm text-[#6B7280]">
                        No audit events match your filter.
                      </td>
                    </tr>
                  )}
                </tbody>
              </table>
            </div>
          </div>
        </>
      ) : (
        <div className="space-y-4">
          <div className="p-4 rounded-2xl bg-[#FAF5FF] border border-[#E9D5FF] text-xs text-[#6B21A8] flex items-start gap-2.5">
            <ShieldAlert className="w-4 h-4 shrink-0 mt-0.5" />
            <div>
              <span className="font-extrabold">No TTL Auto-Delete Compliance Rule:</span> Expired and
              revoked passes remain in <code className="font-mono font-bold">temporary_access_grants</code>{' '}
              forever so <code className="font-mono font-bold">audit_logs</code> references never break.
              Only token hash previews are shown; Doctor Portal always excludes <code className="font-mono">reports.analysis</code>.
            </div>
          </div>

          <div className="bg-white rounded-2xl border border-[#E5E7EB] overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse">
                <thead>
                  <tr className="bg-[#F9FAF8] border-b border-[#E5E7EB] text-[11px] font-extrabold uppercase tracking-wider text-[#6B7280]">
                    <th className="py-3.5 px-5">Pass Code</th>
                    <th className="py-3.5 px-4">Token Hash Preview</th>
                    <th className="py-3.5 px-4">Profile / Scope</th>
                    <th className="py-3.5 px-4">Security</th>
                    <th className="py-3.5 px-4">Status</th>
                    <th className="py-3.5 px-5 text-right">Emergency Control</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#F3F4F6] text-sm">
                  {grants.map((g) => {
                    const isExpired = new Date(g.expires_at).getTime() <= Date.now();
                    const status = g.is_revoked ? 'REVOKED' : isExpired ? 'EXPIRED' : 'ACTIVE';
                    return (
                      <tr key={g._id} className="hover:bg-[#F9FAFB]">
                        <td className="py-4 px-5">
                          <p className="font-mono font-extrabold text-[#1B5E20]">biolens.lk/dr/{g.pass_code}</p>
                          <p className="text-xs text-[#6B7280]">
                            {g.duration_label} · {g.view_count} view(s)
                          </p>
                        </td>
                        <td className="py-4 px-4 font-mono text-xs text-[#6B7280]">
                          {g.access_token_hash_preview}
                        </td>
                        <td className="py-4 px-4 text-xs text-[#374151]">
                          <p className="font-mono font-bold">{g.profile_id}</p>
                          <p className="text-[#6B7280]">{g.shared_report_count} shared report(s)</p>
                        </td>
                        <td className="py-4 px-4">
                          <Badge variant={g.has_otp ? 'mint' : 'neutral'}>
                            <KeyRound className="w-3 h-3" />
                            {g.has_otp ? 'OTP Protected' : 'Link Only'}
                          </Badge>
                        </td>
                        <td className="py-4 px-4">
                          <Badge
                            variant={
                              status === 'ACTIVE' ? 'success' : status === 'REVOKED' ? 'danger' : 'neutral'
                            }
                          >
                            {status}
                          </Badge>
                        </td>
                        <td className="py-4 px-5 text-right">
                          {status === 'ACTIVE' ? (
                            <button
                              onClick={() => setRevokeTarget(g)}
                              className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-[#FEE2E2] hover:bg-[#FECACA] text-[#DC2626] text-xs font-bold cursor-pointer"
                            >
                              <Ban className="w-3.5 h-3.5" />
                              Emergency Revoke
                            </button>
                          ) : (
                            <span className="text-xs text-[#9CA3AF]">
                              {g.revoked_by_admin ? 'Admin Revoked' : 'Closed'}
                            </span>
                          )}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}

      {/* Audit Log Detail Drawer */}
      <SlideOverDrawer
        open={Boolean(selectedLog)}
        onClose={() => setSelectedLog(null)}
        title={selectedLog?.event_type ?? ''}
        subtitle={selectedLog ? `${selectedLog._id} · ${selectedLog.category}` : ''}
      >
        {selectedLog && (
          <div className="space-y-4">
            <div className="grid grid-cols-2 gap-3 text-xs">
              <div className="p-3 rounded-xl bg-[#F9FAFB] border border-[#E5E7EB]">
                <p className="text-[#6B7280] font-bold uppercase text-[10px]">Timestamp</p>
                <p className="font-mono font-semibold text-[#111827] mt-1">{selectedLog.created_at}</p>
              </div>
              <div className="p-3 rounded-xl bg-[#F9FAFB] border border-[#E5E7EB]">
                <p className="text-[#6B7280] font-bold uppercase text-[10px]">Source IP</p>
                <p className="font-mono font-semibold text-[#111827] mt-1">{selectedLog.ip_address}</p>
              </div>
              <div className="p-3 rounded-xl bg-[#F9FAFB] border border-[#E5E7EB] col-span-2">
                <p className="text-[#6B7280] font-bold uppercase text-[10px]">Actor &amp; Target</p>
                <p className="font-semibold text-[#111827] mt-1">
                  {selectedLog.actor_label} → <code className="font-mono">{selectedLog.target_id}</code>
                </p>
              </div>
            </div>

            <div className="p-4 rounded-2xl bg-[#F9FAFB] border border-[#E5E7EB] text-sm text-[#111827]">
              <p className="text-[11px] font-extrabold uppercase tracking-wider text-[#6B7280] mb-1">
                Event Summary
              </p>
              {selectedLog.summary}
              {selectedLog.reason && (
                <p className="mt-2 pt-2 border-t border-[#E5E7EB] text-xs text-[#4B5563]">
                  <span className="font-bold">Audit Reason:</span> {selectedLog.reason}
                </p>
              )}
            </div>

            <div>
              <div className="flex items-center justify-between mb-1.5">
                <p className="text-xs font-extrabold uppercase tracking-wider text-[#374151]">
                  Immutable JSON Metadata
                </p>
                <button
                  onClick={() =>
                    triggerDownload(
                      `${selectedLog._id}.json`,
                      JSON.stringify(selectedLog, null, 2),
                      'application/json',
                    )
                  }
                  className="text-xs font-bold text-[#1B5E20] inline-flex items-center gap-1 hover:underline cursor-pointer"
                >
                  <Download className="w-3.5 h-3.5" />
                  Download Record
                </button>
              </div>
              <pre className="p-4 rounded-2xl bg-[#111827] text-[#D1FAE5] text-xs font-mono overflow-x-auto leading-relaxed">
                {JSON.stringify(selectedLog.metadata ?? {}, null, 2)}
              </pre>
            </div>
          </div>
        )}
      </SlideOverDrawer>

      <ConfirmAuditModal
        open={Boolean(revokeTarget)}
        onClose={() => setRevokeTarget(null)}
        onConfirm={(reason) => {
          if (revokeTarget) revokeDoctorGrant(revokeTarget._id, reason);
        }}
        title={`Emergency Revoke Pass ${revokeTarget?.pass_code}?`}
        description="Immediately blocks Doctor Share Web access and invalidates any future signed PDF links while retaining the grant record for PDPA compliance."
        confirmLabel="Revoke Doctor Pass"
        tone="danger"
        requireReason={true}
      />
    </div>
  );
}
