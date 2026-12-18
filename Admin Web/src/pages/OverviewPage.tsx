import {
  Activity,
  ArrowUpRight,
  Building2,
  CheckCircle2,
  HeadphonesIcon,
  QrCode,
  ShieldCheck,
  Star,
  Users,
} from 'lucide-react';
import {
  Area,
  AreaChart,
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { useAdmin } from '../context/AdminContext';
import { Badge, PageHeader, formatRelativeDate } from '../components/ui/SharedUI';
import type { AdminNavSection } from '../types/admin';

export function OverviewPage({ onNavigate }: { onNavigate: (section: AdminNavSection) => void }) {
  const { users, labs, tickets, grants, auditLogs, telemetry, unmatched } = useAdmin();

  const activeUsers = users.filter((u) => u.status === 'active').length;
  const verifiedLabs = labs.filter((l) => l.status === 'verified').length;
  const pendingLabs = labs.filter((l) => l.status === 'pending');
  const openTickets = tickets.filter((t) => !t.is_resolved);
  const ratedTickets = tickets.filter((t) => t.user_rating !== null);
  const avgCsat =
    ratedTickets.length > 0
      ? (ratedTickets.reduce((sum, t) => sum + (t.user_rating ?? 0), 0) / ratedTickets.length).toFixed(1)
      : '—';
  const activeGrants = grants.filter(
    (g) => !g.is_revoked && new Date(g.expires_at).getTime() > Date.now(),
  ).length;
  const totalRedacted = Object.values(telemetry.pdpa_redactions).reduce((a, b) => a + b, 0);

  const roleChartData = [
    { role: 'Patients', count: users.filter((u) => u.role === 'patient').length },
    { role: 'Lab Admins', count: users.filter((u) => u.role === 'lab_admin').length },
    { role: 'Sys Admins', count: users.filter((u) => u.role === 'system_admin').length },
  ];

  const kpis = [
    {
      label: 'Active Accounts',
      value: activeUsers,
      sub: `${users.length} total registered`,
      icon: Users,
      tone: 'bg-[#E8F5E9] text-[#1B5E20]',
      target: 'users' as AdminNavSection,
    },
    {
      label: 'Verified Partner Labs',
      value: verifiedLabs,
      sub: `${pendingLabs.length} awaiting approval`,
      icon: Building2,
      tone: 'bg-[#E0F2FE] text-[#0369A1]',
      target: 'labs' as AdminNavSection,
    },
    {
      label: 'Open Support Tickets',
      value: openTickets.length,
      sub: `CSAT Avg: ${avgCsat}/5.0`,
      icon: HeadphonesIcon,
      tone: openTickets.length > 0 ? 'bg-[#FEF3C7] text-[#B45309]' : 'bg-[#DCFCE7] text-[#166534]',
      target: 'support' as AdminNavSection,
    },
    {
      label: 'Active Doctor Passes',
      value: activeGrants,
      sub: `${grants.length} tracked in grants`,
      icon: QrCode,
      tone: 'bg-[#F3E8FF] text-[#6B21A8]',
      target: 'compliance' as AdminNavSection,
    },
    {
      label: 'PII Entities Redacted',
      value: totalRedacted.toLocaleString(),
      sub: 'Presidio Firewall (PDPA)',
      icon: ShieldCheck,
      tone: 'bg-[#DCFCE7] text-[#15803D]',
      target: 'operations' as AdminNavSection,
    },
  ];

  return (
    <div className="space-y-6">
      <PageHeader
        title="Executive Overview"
        subtitle="Real-time governance KPIs across BioLens Mobile App, User Web, Lab Admin Portal, and Doctor Share Web (strictly PII-free)."
      />

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-5 gap-4">
        {kpis.map((kpi) => {
          const Icon = kpi.icon;
          return (
            <button
              key={kpi.label}
              onClick={() => onNavigate(kpi.target)}
              className="group flex flex-col justify-between rounded-2xl border border-[#E5E7EB] bg-white p-5 text-left transition hover:border-[#1B5E20]/40 hover:shadow-md cursor-pointer"
            >
              <div className="flex items-center justify-between w-full">
                <div className={`flex h-10 w-10 items-center justify-center rounded-xl ${kpi.tone}`}>
                  <Icon className="h-5 w-5" />
                </div>
                <ArrowUpRight className="h-4 w-4 text-[#9CA3AF] transition group-hover:text-[#1B5E20]" />
              </div>
              <div className="mt-4">
                <p className="text-2xl font-black tracking-tight text-[#111827]">{kpi.value}</p>
                <p className="mt-0.5 text-xs font-bold text-[#4B5563]">{kpi.label}</p>
                <p className="mt-1 text-[11px] text-[#6B7280]">{kpi.sub}</p>
              </div>
            </button>
          );
        })}
      </div>

      {/* Charts Row */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <div className="lg:col-span-2 rounded-2xl border border-[#E5E7EB] bg-white p-6">
          <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
            <div>
              <h2 className="text-base font-extrabold text-[#111827]">Report Ingestion Volume (7 Days)</h2>
              <p className="text-xs text-[#6B7280]">
                User uploads (Mobile &amp; Web) vs. Direct Verified Lab Deliveries
              </p>
            </div>
            <div className="flex items-center gap-3 text-xs font-semibold text-[#4B5563]">
              <span className="flex items-center gap-1.5">
                <span className="h-2.5 w-2.5 rounded-full bg-[#1B5E20]" />
                User Uploads
              </span>
              <span className="flex items-center gap-1.5">
                <span className="h-2.5 w-2.5 rounded-full bg-[#10B981]" />
                Lab Delivered
              </span>
            </div>
          </div>

          <div className="h-64 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={telemetry.ingestion_series}>
                <defs>
                  <linearGradient id="upGrad" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#1B5E20" stopOpacity={0.25} />
                    <stop offset="95%" stopColor="#1B5E20" stopOpacity={0.02} />
                  </linearGradient>
                  <linearGradient id="labGrad" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#10B981" stopOpacity={0.25} />
                    <stop offset="95%" stopColor="#10B981" stopOpacity={0.02} />
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" stroke="#F3F4F6" />
                <XAxis dataKey="day" tick={{ fontSize: 12, fill: '#6B7280' }} />
                <YAxis tick={{ fontSize: 12, fill: '#6B7280' }} />
                <Tooltip contentStyle={{ borderRadius: 12, border: '1px solid #E5E7EB', fontSize: 12 }} />
                <Area
                  type="monotone"
                  dataKey="user_uploads"
                  name="User Uploads"
                  stroke="#1B5E20"
                  strokeWidth={2.2}
                  fill="url(#upGrad)"
                />
                <Area
                  type="monotone"
                  dataKey="lab_delivered"
                  name="Lab Delivered"
                  stroke="#10B981"
                  strokeWidth={2.2}
                  fill="url(#labGrad)"
                />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div className="flex flex-col justify-between rounded-2xl border border-[#E5E7EB] bg-white p-6">
          <div>
            <h2 className="text-base font-extrabold text-[#111827]">Account Role Breakdown</h2>
            <p className="text-xs text-[#6B7280]">Identities across biolens.users</p>
            <div className="mt-4 h-44 w-full">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={roleChartData} layout="vertical" margin={{ left: 10 }}>
                  <CartesianGrid strokeDasharray="3 3" stroke="#F3F4F6" horizontal={false} />
                  <XAxis type="number" allowDecimals={false} tick={{ fontSize: 12, fill: '#6B7280' }} />
                  <YAxis
                    type="category"
                    dataKey="role"
                    width={78}
                    tick={{ fontSize: 12, fill: '#374151', fontWeight: 600 }}
                  />
                  <Tooltip contentStyle={{ borderRadius: 12, border: '1px solid #E5E7EB', fontSize: 12 }} />
                  <Bar dataKey="count" fill="#1B5E20" radius={[0, 8, 8, 0]} barSize={22} />
                </BarChart>
              </ResponsiveContainer>
            </div>
          </div>

          <div className="mt-4 rounded-xl border border-[#BBF7D0] bg-[#F0FDF4] p-3.5">
            <div className="flex items-center justify-between">
              <span className="flex items-center gap-1.5 text-xs font-bold text-[#166534]">
                <Activity className="h-4 w-4" />
                All {telemetry.services.length} Core Services Healthy
              </span>
              <button
                onClick={() => onNavigate('operations')}
                className="text-xs font-bold text-[#1B5E20] hover:underline cursor-pointer"
              >
                Inspect
              </button>
            </div>
            <p className="mt-1 text-[11px] text-[#15803D]">
              PyMuPDF: {telemetry.ocr_quality.digital_pdf_pct}% · Azure Doc Intel:{' '}
              {telemetry.ocr_quality.azure_doc_intel_pct}%
            </p>
          </div>
        </div>
      </div>

      {/* Bottom Row: Action Queue + Recent Audit Trail */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <div className="rounded-2xl border border-[#E5E7EB] bg-white p-6">
          <div className="mb-4 flex items-center justify-between">
            <div>
              <h2 className="text-base font-extrabold text-[#111827]">Pending Action Queue</h2>
              <p className="text-xs text-[#6B7280]">Items awaiting System Admin attention</p>
            </div>
            <Badge variant={pendingLabs.length + openTickets.length + unmatched.length > 0 ? 'warning' : 'success'}>
              {pendingLabs.length + openTickets.length + unmatched.length} pending
            </Badge>
          </div>

          <div className="space-y-3">
            {pendingLabs.map((lab) => (
              <div
                key={lab._id}
                className="flex items-center justify-between gap-3 rounded-xl border border-[#FDE68A] bg-[#FFFBEB] px-4 py-3"
              >
                <div className="min-w-0">
                  <p className="truncate text-sm font-bold text-[#111827]">{lab.name}</p>
                  <p className="text-xs text-[#92400E]">
                    Pending Lab Verification · {lab.accreditation_number}
                  </p>
                </div>
                <button
                  onClick={() => onNavigate('labs')}
                  className="shrink-0 rounded-lg bg-[#1B5E20] px-3 py-1.5 text-xs font-bold text-white hover:bg-[#144517] cursor-pointer"
                >
                  Review Lab
                </button>
              </div>
            ))}

            {openTickets.map((ticket) => (
              <div
                key={ticket._id}
                className="flex items-center justify-between gap-3 rounded-xl border border-[#FECACA] bg-[#FEF2F2] px-4 py-3"
              >
                <div className="min-w-0">
                  <p className="truncate text-sm font-bold text-[#111827]">{ticket.subject}</p>
                  <p className="text-xs text-[#991B1B]">
                    Open Ticket {ticket.ticket_code} by @{ticket.username}
                  </p>
                </div>
                <button
                  onClick={() => onNavigate('support')}
                  className="shrink-0 rounded-lg bg-[#111827] px-3 py-1.5 text-xs font-bold text-white hover:bg-[#374151] cursor-pointer"
                >
                  Reply
                </button>
              </div>
            ))}

            {unmatched.length > 0 && (
              <div className="flex items-center justify-between gap-3 rounded-xl border border-[#E5E7EB] bg-[#F9FAFB] px-4 py-3">
                <div className="min-w-0">
                  <p className="text-sm font-bold text-[#111827]">
                    {unmatched.length} Unmatched OCR Biomarker Names
                  </p>
                  <p className="text-xs text-[#6B7280]">
                    Map Sri Lankan lab abbreviations into biomarker_catalog
                  </p>
                </div>
                <button
                  onClick={() => onNavigate('catalog')}
                  className="shrink-0 rounded-lg border border-[#1B5E20] px-3 py-1.5 text-xs font-bold text-[#1B5E20] hover:bg-[#E8F5E9] cursor-pointer"
                >
                  Map Now
                </button>
              </div>
            )}

            {pendingLabs.length === 0 && openTickets.length === 0 && unmatched.length === 0 && (
              <div className="flex items-center gap-3 rounded-xl border border-[#BBF7D0] bg-[#F0FDF4] p-4 text-sm font-bold text-[#166534]">
                <CheckCircle2 className="h-5 w-5" />
                All governance queues are clear!
              </div>
            )}
          </div>
        </div>

        <div className="rounded-2xl border border-[#E5E7EB] bg-white p-6">
          <div className="mb-4 flex items-center justify-between">
            <div>
              <h2 className="text-base font-extrabold text-[#111827]">Recent Audit Events</h2>
              <p className="text-xs text-[#6B7280]">Latest immutable entries in audit_logs</p>
            </div>
            <button
              onClick={() => onNavigate('compliance')}
              className="text-xs font-bold text-[#1B5E20] hover:underline cursor-pointer"
            >
              View All ({auditLogs.length})
            </button>
          </div>

          <div className="space-y-2.5">
            {auditLogs.slice(0, 5).map((log) => (
              <div
                key={log._id}
                className="flex items-start justify-between gap-3 rounded-xl border border-[#F3F4F6] bg-[#F9FAFB] px-3.5 py-2.5"
              >
                <div className="min-w-0">
                  <div className="flex items-center gap-2 flex-wrap">
                    <Badge
                      variant={
                        log.category === 'ADMIN_ACTION'
                          ? 'mint'
                          : log.category === 'SYSTEM_SECURITY'
                            ? 'danger'
                            : log.category === 'DOCTOR_ACCESS'
                              ? 'purple'
                              : log.category === 'LAB_DELIVERY'
                                ? 'info'
                                : 'warning'
                      }
                    >
                      {log.category}
                    </Badge>
                    <span className="font-mono text-xs font-bold text-[#111827]">{log.event_type}</span>
                  </div>
                  <p className="mt-1 truncate text-xs text-[#6B7280]">{log.summary}</p>
                </div>
                <span className="shrink-0 font-mono text-[11px] text-[#9CA3AF]">
                  {formatRelativeDate(log.created_at)}
                </span>
              </div>
            ))}
          </div>

          {ratedTickets.length > 0 && (
            <div className="mt-4 flex items-center justify-between rounded-xl border border-[#FDE68A] bg-[#FFFBEB] px-3.5 py-2.5 text-xs">
              <span className="flex items-center gap-1.5 font-bold text-[#92400E]">
                <Star className="h-4 w-4 fill-[#F59E0B] text-[#F59E0B]" />
                Support Satisfaction Rating: {avgCsat} / 5.0
              </span>
              <span className="text-[#B45309]">{ratedTickets.length} rated ticket(s)</span>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
