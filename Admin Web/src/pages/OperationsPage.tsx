import React, { useState } from 'react';
import {
  Activity,
  AlertTriangle,
  Bot,
  CheckCircle2,
  FileSearch,
  Megaphone,
  Save,
  Send,
  Settings,
  ShieldCheck,
} from 'lucide-react';
import {
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { useAdmin } from '../context/AdminContext';
import {
  Badge,
  ConfirmAuditModal,
  PageHeader,
  formatRelativeDate,
} from '../components/ui/SharedUI';
import type { BroadcastAnnouncement, PlatformConfig } from '../types/admin';

export function OperationsPage() {
  const { telemetry, broadcasts, config, sendBroadcast, savePlatformConfig } = useAdmin();

  // Broadcast form
  const [title, setTitle] = useState('');
  const [message, setMessage] = useState('');
  const [audience, setAudience] = useState<BroadcastAnnouncement['audience']>('all_users');
  const [severity, setSeverity] = useState<BroadcastAnnouncement['severity']>('info');

  // Config draft
  const [draft, setDraft] = useState<PlatformConfig>(config);
  const [confirmSave, setConfirmSave] = useState(false);

  const redactionData = [
    { label: 'Patient Names', count: telemetry.pdpa_redactions.patient_names },
    { label: 'NIC Numbers', count: telemetry.pdpa_redactions.nic_numbers },
    { label: 'Exact DOBs', count: telemetry.pdpa_redactions.exact_dobs },
    { label: 'Doctor Names', count: telemetry.pdpa_redactions.doctor_names },
    { label: 'Phone Numbers', count: telemetry.pdpa_redactions.phone_numbers },
  ];
  const totalRedacted = redactionData.reduce((s, d) => s + d.count, 0);
  const ocrAcceptPct = (
    (telemetry.ocr_quality.accepted_reports /
      (telemetry.ocr_quality.accepted_reports + telemetry.ocr_quality.retake_required)) *
    100
  ).toFixed(1);

  const handleBroadcast = (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim() || !message.trim()) return;
    sendBroadcast({
      title: title.trim(),
      message: message.trim(),
      audience,
      severity,
    });
    setTitle('');
    setMessage('');
  };

  return (
    <div className="space-y-6">
      <PageHeader
        title="System Health, Broadcasts & Platform Config"
        subtitle="Monitor live pipeline health, prove PDPA PII redaction compliance, broadcast announcements, and control feature flags."
      />

      {/* Service Health Cards */}
      <div>
        <h3 className="text-xs font-extrabold uppercase tracking-wider text-[#6B7280] mb-3 flex items-center gap-1.5">
          <Activity className="w-4 h-4 text-[#1B5E20]" />
          Live Infrastructure &amp; AI Pipeline Status
        </h3>
        <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
          {telemetry.services.map((svc) => (
            <div
              key={svc.id}
              className="bg-white rounded-2xl p-5 border border-[#E5E7EB] flex flex-col justify-between"
            >
              <div className="flex items-start justify-between gap-2">
                <p className="text-sm font-extrabold text-[#111827]">{svc.name}</p>
                <Badge
                  variant={
                    svc.status === 'operational'
                      ? 'success'
                      : svc.status === 'degraded'
                        ? 'warning'
                        : 'danger'
                  }
                >
                  {svc.status.toUpperCase()}
                </Badge>
              </div>
              <p className="text-xs text-[#4B5563] mt-2 leading-relaxed">{svc.detail}</p>
              <div className="mt-4 pt-3 border-t border-[#F3F4F6] flex items-center justify-between text-xs font-mono">
                <span className="text-[#6B7280]">Latency: {svc.latency_ms}ms</span>
                <span className="font-bold text-[#16A34A]">Uptime {svc.uptime_pct}%</span>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* PDPA Redaction Proof & OCR/AI Safety */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        <div className="lg:col-span-7 bg-white rounded-2xl p-6 border border-[#E5E7EB]">
          <div className="flex items-start justify-between gap-3 mb-4">
            <div>
              <h3 className="text-base font-extrabold text-[#111827] flex items-center gap-2">
                <ShieldCheck className="w-5 h-5 text-[#1B5E20]" />
                PDPA Privacy Firewall Proof (Presidio In-RAM)
              </h3>
              <p className="text-xs text-[#6B7280] mt-0.5">
                Aggregate <code className="font-mono">redaction_counts</code> masked before LLM or MongoDB storage.
              </p>
            </div>
            <Badge variant="mint">{totalRedacted.toLocaleString()} Entities Redacted</Badge>
          </div>

          <div className="h-60">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={redactionData}>
                <CartesianGrid strokeDasharray="3 3" stroke="#F3F4F6" />
                <XAxis dataKey="label" tick={{ fontSize: 11, fill: '#374151', fontWeight: 600 }} />
                <YAxis tick={{ fontSize: 11, fill: '#6B7280' }} />
                <Tooltip contentStyle={{ borderRadius: 12, border: '1px solid #E5E7EB', fontSize: 12 }} />
                <Bar dataKey="count" name="Redacted Count" fill="#0E7A50" radius={[8, 8, 0, 0]} barSize={38} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        <div className="lg:col-span-5 space-y-4">
          <div className="bg-white rounded-2xl p-5 border border-[#E5E7EB]">
            <div className="flex items-center justify-between mb-3">
              <h4 className="text-sm font-extrabold text-[#111827] flex items-center gap-2">
                <FileSearch className="w-4 h-4 text-[#0284C7]" />
                OCR Quality Gate Metrics
              </h4>
              <Badge variant="info">{ocrAcceptPct}% Accepted</Badge>
            </div>
            <div className="grid grid-cols-2 gap-3 text-xs">
              <div className="p-3 rounded-xl bg-[#F9FAFB]">
                <p className="text-[#6B7280]">Confirmed Reports</p>
                <p className="text-xl font-extrabold text-[#111827] mt-0.5">
                  {telemetry.ocr_quality.accepted_reports}
                </p>
              </div>
              <div className="p-3 rounded-xl bg-[#FFFBEB]">
                <p className="text-[#92400E]">retake_required</p>
                <p className="text-xl font-extrabold text-[#B45309] mt-0.5">
                  {telemetry.ocr_quality.retake_required}
                </p>
              </div>
            </div>
            <p className="text-xs text-[#6B7280] mt-3">
              Engine Split: <strong>{telemetry.ocr_quality.digital_pdf_pct}%</strong> PyMuPDF Native ($0) ·{' '}
              <strong>{telemetry.ocr_quality.azure_doc_intel_pct}%</strong> Azure Doc Intel
            </p>
          </div>

          <div className="bg-white rounded-2xl p-5 border border-[#E5E7EB]">
            <h4 className="text-sm font-extrabold text-[#111827] flex items-center gap-2">
              <Bot className="w-4 h-4 text-[#7C3AED]" />
              Privacy-Safe AI Safety Counters
            </h4>
            <p className="text-xs text-[#6B7280] mt-0.5">
              Aggregated flags only — private chat transcripts are never accessible.
            </p>
            <div className="grid grid-cols-2 gap-3 mt-3 text-xs">
              <div className="p-3 rounded-xl bg-[#F9FAFB]">
                <p className="text-[#6B7280]">Cached Analyses</p>
                <p className="text-lg font-extrabold text-[#111827] mt-0.5">
                  {telemetry.ai_safety.total_analyses_cached}
                </p>
              </div>
              <div className="p-3 rounded-xl bg-[#FEF2F2]">
                <p className="text-[#991B1B]">safety_flagged Chats</p>
                <p className="text-lg font-extrabold text-[#DC2626] mt-0.5">
                  {telemetry.ai_safety.safety_flagged_chats}
                </p>
              </div>
            </div>
            <div className="mt-3 p-2.5 rounded-xl bg-[#F0FDF4] text-xs font-bold text-[#166534] flex items-center gap-1.5">
              <CheckCircle2 className="w-4 h-4" />
              Model: {telemetry.ai_safety.provider} · 100% Medical Disclaimer Enforced
            </div>
          </div>
        </div>
      </div>

      {/* Broadcasts + Platform Configuration */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
        {/* Broadcast Composer & Log */}
        <div className="lg:col-span-6 space-y-4">
          <form
            onSubmit={handleBroadcast}
            className="bg-white rounded-2xl p-6 border border-[#E5E7EB] space-y-4"
          >
            <div className="flex items-center gap-2.5">
              <div className="w-9 h-9 rounded-xl bg-[#E8F5E9] text-[#1B5E20] flex items-center justify-center">
                <Megaphone className="w-4 h-4" />
              </div>
              <div>
                <h3 className="text-base font-extrabold text-[#111827]">System Broadcasts</h3>
                <p className="text-xs text-[#6B7280]">
                  Push announcements into Mobile App &amp; User Web <code className="font-mono">notifications</code>
                </p>
              </div>
            </div>

            <div>
              <label className="block text-xs font-bold text-[#374151] mb-1">Headline *</label>
              <input
                required
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                placeholder="e.g. Scheduled Maintenance Window Tonight"
                className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3.5 py-2 text-sm"
              />
            </div>

            <div>
              <label className="block text-xs font-bold text-[#374151] mb-1">Announcement Body *</label>
              <textarea
                required
                rows={3}
                value={message}
                onChange={(e) => setMessage(e.target.value)}
                placeholder="Write concise details displayed to targeted users..."
                className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3.5 py-2 text-sm"
              />
            </div>

            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="block text-xs font-bold text-[#374151] mb-1">Target Audience</label>
                <select
                  value={audience}
                  onChange={(e) => setAudience(e.target.value as BroadcastAnnouncement['audience'])}
                  className="w-full rounded-xl border border-[#D1D5DB] px-3 py-2 text-xs font-bold bg-white"
                >
                  <option value="all_users">All Active Users</option>
                  <option value="patients">Patients (Mobile &amp; Web)</option>
                  <option value="lab_admins">Lab Admins Only</option>
                </select>
              </div>
              <div>
                <label className="block text-xs font-bold text-[#374151] mb-1">Severity Badge</label>
                <select
                  value={severity}
                  onChange={(e) => setSeverity(e.target.value as BroadcastAnnouncement['severity'])}
                  className="w-full rounded-xl border border-[#D1D5DB] px-3 py-2 text-xs font-bold bg-white"
                >
                  <option value="info">Info</option>
                  <option value="success">Success / Launch</option>
                  <option value="warning">Maintenance Warning</option>
                </select>
              </div>
            </div>

            <button
              type="submit"
              className="w-full py-2.5 px-4 rounded-xl bg-[#1B5E20] hover:bg-[#144517] text-white text-xs font-bold inline-flex items-center justify-center gap-2 cursor-pointer"
            >
              <Send className="w-3.5 h-3.5" />
              Send Broadcast Notification
            </button>
          </form>

          <div className="bg-white rounded-2xl p-5 border border-[#E5E7EB]">
            <h4 className="text-xs font-extrabold uppercase tracking-wider text-[#6B7280] mb-3">
              Sent Broadcast History ({broadcasts.length})
            </h4>
            <div className="space-y-2.5">
              {broadcasts.map((b) => (
                <div key={b._id} className="p-3.5 rounded-xl bg-[#F9FAFB] border border-[#F3F4F6] text-xs">
                  <div className="flex items-start justify-between gap-2">
                    <p className="font-bold text-[#111827]">{b.title}</p>
                    <Badge variant={b.severity === 'warning' ? 'warning' : b.severity === 'success' ? 'success' : 'info'}>
                      {b.audience}
                    </Badge>
                  </div>
                  <p className="text-[#4B5563] mt-1">{b.message}</p>
                  <p className="text-[11px] text-[#9CA3AF] mt-2 font-mono">
                    {b.recipient_count} recipients · {formatRelativeDate(b.created_at)}
                  </p>
                </div>
              ))}
            </div>
          </div>
        </div>

        {/* Platform Configuration & Feature Flags */}
        <div className="lg:col-span-6">
          <div className="bg-white rounded-2xl p-6 border border-[#E5E7EB] space-y-4">
            <div className="flex items-center gap-2.5">
              <div className="w-9 h-9 rounded-xl bg-[#F3F4F6] text-[#111827] flex items-center justify-center">
                <Settings className="w-4 h-4" />
              </div>
              <div>
                <h3 className="text-base font-extrabold text-[#111827]">
                  Platform Settings &amp; Feature Flags
                </h3>
                <p className="text-xs text-[#6B7280]">
                  Last updated {formatRelativeDate(config.updated_at)}
                </p>
              </div>
            </div>

            {/* Maintenance Mode */}
            <div className="p-4 rounded-2xl bg-[#FFFBEB] border border-[#FDE68A] space-y-2.5">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-sm font-extrabold text-[#92400E] flex items-center gap-1.5">
                    <AlertTriangle className="w-4 h-4" />
                    Maintenance Mode
                  </p>
                  <p className="text-xs text-[#B45309]">
                    Shows maintenance banner across Mobile App &amp; User Web App.
                  </p>
                </div>
                <input
                  type="checkbox"
                  checked={draft.maintenance_mode}
                  onChange={(e) => setDraft({ ...draft, maintenance_mode: e.target.checked })}
                  className="w-5 h-5 accent-[#1B5E20] cursor-pointer"
                />
              </div>
              <input
                value={draft.maintenance_banner}
                onChange={(e) => setDraft({ ...draft, maintenance_banner: e.target.value })}
                className="w-full rounded-xl border border-[#FCD34D] bg-white px-3 py-2 text-xs"
              />
            </div>

            {/* AI Kill-Switch */}
            <div className="p-4 rounded-2xl border border-[#E5E7EB] flex items-center justify-between gap-4">
              <div>
                <p className="text-sm font-bold text-[#111827]">Gemini AI Report Enrichment</p>
                <p className="text-xs text-[#6B7280]">
                  Toggle off to pause LLM enrichment during API quota spikes (OCR stays active).
                </p>
              </div>
              <input
                type="checkbox"
                checked={draft.ai_enrichment_enabled}
                onChange={(e) => setDraft({ ...draft, ai_enrichment_enabled: e.target.checked })}
                className="w-5 h-5 accent-[#1B5E20] cursor-pointer"
              />
            </div>

            {/* Medical Disclaimer */}
            <div className="p-4 rounded-2xl border border-[#E5E7EB] flex items-center justify-between gap-4">
              <div>
                <p className="text-sm font-bold text-[#111827]">Enforce Non-Diagnostic Disclaimer</p>
                <p className="text-xs text-[#6B7280]">
                  Guarantees every AI report summary and chat turn embeds BioLens educational disclaimer.
                </p>
              </div>
              <input
                type="checkbox"
                checked={draft.enforce_ai_disclaimer}
                onChange={(e) => setDraft({ ...draft, enforce_ai_disclaimer: e.target.checked })}
                className="w-5 h-5 accent-[#1B5E20] cursor-pointer"
              />
            </div>

            {/* Limits */}
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
              <div>
                <label className="block text-xs font-bold text-[#374151] mb-1">Max Upload (MB)</label>
                <input
                  type="number"
                  min={2}
                  max={25}
                  value={draft.max_upload_mb}
                  onChange={(e) => setDraft({ ...draft, max_upload_mb: Number(e.target.value) })}
                  className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3 py-2 text-sm font-bold"
                />
              </div>
              <div>
                <label className="block text-xs font-bold text-[#374151] mb-1">Max Dr. Share (Days)</label>
                <input
                  type="number"
                  min={1}
                  max={30}
                  value={draft.max_doctor_share_days}
                  onChange={(e) =>
                    setDraft({ ...draft, max_doctor_share_days: Number(e.target.value) })
                  }
                  className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3 py-2 text-sm font-bold"
                />
              </div>
              <div>
                <label className="block text-xs font-bold text-[#374151] mb-1">OCR Clarity Gate</label>
                <select
                  value={draft.ocr_clarity_strictness}
                  onChange={(e) =>
                    setDraft({
                      ...draft,
                      ocr_clarity_strictness: e.target.value as PlatformConfig['ocr_clarity_strictness'],
                    })
                  }
                  className="w-full rounded-xl border border-[#D1D5DB] bg-white px-3 py-2 text-sm font-bold"
                >
                  <option value="relaxed">Relaxed</option>
                  <option value="standard">Standard</option>
                  <option value="strict">Strict</option>
                </select>
              </div>
            </div>

            <button
              type="button"
              onClick={() => setConfirmSave(true)}
              className="w-full py-2.5 px-4 rounded-xl bg-[#111827] hover:bg-[#374151] text-white text-xs font-bold inline-flex items-center justify-center gap-2 cursor-pointer"
            >
              <Save className="w-4 h-4" />
              Save Platform Configuration
            </button>
          </div>
        </div>
      </div>

      <ConfirmAuditModal
        open={confirmSave}
        onClose={() => setConfirmSave(false)}
        onConfirm={(reason) => savePlatformConfig(draft, reason)}
        title="Apply Platform Configuration Changes?"
        description="Global operational settings affect Mobile App, User Web, and backend ingestion services immediately."
        confirmLabel="Apply Settings"
        tone="primary"
        requireReason={true}
      />
    </div>
  );
}
