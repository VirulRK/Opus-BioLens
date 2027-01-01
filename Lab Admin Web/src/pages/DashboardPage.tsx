import React from 'react';
import { Link } from 'react-router-dom';
import {
  AlertTriangle,
  ArrowRight,
  CheckCircle2,
  Clock,
  FileUp,
  RefreshCw,
  TrendingUp,
} from 'lucide-react';
import { useLab } from '../context/LabContext';

export const DashboardPage: React.FC = () => {
  const { stats, deliveries, branch, loading, refreshData } = useLab();
  const recent = deliveries.slice(0, 6);

  return (
    <div className="space-y-6">
      {/* Hero Banner */}
      <div className="flex flex-col justify-between gap-4 rounded-3xl bg-forest p-6 text-white shadow-md sm:flex-row sm:items-center">
        <div>
          <p className="text-xs font-bold uppercase tracking-wider text-emerald-200">
            Partner Laboratory Dashboard
          </p>
          <h1 className="mt-1 text-2xl font-extrabold tracking-tight">{branch.lab_name}</h1>
          <p className="mt-1 text-sm text-emerald-100">
            Upload verified lab reports directly to patient BioLens profiles with automated OCR &amp;
            PII protection.
          </p>
        </div>
        <div className="flex shrink-0 items-center gap-2.5">
          <button
            type="button"
            onClick={() => void refreshData()}
            disabled={loading}
            className="inline-flex items-center gap-1.5 rounded-xl bg-white/15 px-3.5 py-2.5 text-xs font-bold text-white hover:bg-white/25 disabled:opacity-60"
          >
            <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
            Refresh
          </button>
          <Link
            to="/upload"
            className="inline-flex items-center gap-2 rounded-xl bg-white px-4 py-2.5 text-sm font-extrabold text-forest shadow-sm hover:bg-mint"
          >
            <FileUp className="h-4 w-4" />
            Push Lab Report
          </Link>
        </div>
      </div>

      {/* 4 Compact KPI Cards */}
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <KpiCard
          label="Delivered Today"
          value={String(stats.delivered_today)}
          subtext="Verified reports pushed"
          icon={<Clock className="h-5 w-5 text-forest" />}
          accent="bg-mint"
        />
        <KpiCard
          label="Total Verified"
          value={String(stats.total_verified)}
          subtext="Active in patient timelines"
          icon={<CheckCircle2 className="h-5 w-5 text-emerald-700" />}
          accent="bg-emerald-50"
        />
        <KpiCard
          label="Retake / Failed"
          value={String(stats.needs_retake_or_failed)}
          subtext="Blocked by OCR quality gate"
          icon={<AlertTriangle className="h-5 w-5 text-amber-600" />}
          accent="bg-amber-50"
        />
        <KpiCard
          label="Delivery Success"
          value={`${stats.success_rate_pct}%`}
          subtext="OCR & ingestion pass rate"
          icon={<TrendingUp className="h-5 w-5 text-forest" />}
          accent="bg-mint"
        />
      </div>

      {/* Recent Deliveries Table */}
      <div className="rounded-2xl border border-emerald-100 bg-white shadow-xs">
        <div className="flex items-center justify-between border-b border-emerald-100 px-5 py-4">
          <div>
            <h2 className="text-base font-extrabold text-gray-900">Recent Report Deliveries</h2>
            <p className="text-xs text-gray-500">
              Latest lab PDFs and scans pushed from {branch.branch_name}
            </p>
          </div>
          <Link
            to="/deliveries"
            className="inline-flex items-center gap-1 text-xs font-bold text-forest hover:underline"
          >
            View All ({deliveries.length})
            <ArrowRight className="h-3.5 w-3.5" />
          </Link>
        </div>

        {recent.length === 0 ? (
          <div className="px-6 py-12 text-center">
            <p className="text-sm font-semibold text-gray-600">No reports delivered yet.</p>
            <Link
              to="/upload"
              className="mt-3 inline-flex items-center gap-1.5 rounded-xl bg-forest px-4 py-2 text-xs font-bold text-white"
            >
              <FileUp className="h-3.5 w-3.5" />
              Push Your First Lab Report
            </Link>
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-left text-sm">
              <thead className="bg-gray-50/80 text-xs font-bold uppercase text-gray-500">
                <tr>
                  <th className="px-5 py-3">Patient</th>
                  <th className="px-5 py-3">Report Title</th>
                  <th className="px-5 py-3">Test Date</th>
                  <th className="px-5 py-3">Biomarkers</th>
                  <th className="px-5 py-3">Status</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-100">
                {recent.map((row) => (
                  <tr key={row.id} className="hover:bg-mint-soft/40">
                    <td className="px-5 py-3.5">
                      <p className="font-mono font-semibold text-gray-900">{row.patient_mobile}</p>
                      {row.patient_name && (
                        <p className="text-xs text-gray-400">{row.patient_name}</p>
                      )}
                    </td>
                    <td className="px-5 py-3.5">
                      <p className="font-semibold text-gray-800">{row.report_title}</p>
                      <p className="text-xs text-gray-400">{row.filename}</p>
                    </td>
                    <td className="px-5 py-3.5 font-mono text-xs text-gray-600">
                      {row.test_date}
                    </td>
                    <td className="px-5 py-3.5 text-xs font-semibold text-gray-700">
                      {row.biomarker_count} total
                      {row.abnormal_count > 0 && (
                        <span className="ml-1.5 rounded bg-red-50 px-1.5 py-0.5 text-[11px] font-bold text-red-700">
                          {row.abnormal_count} out of range
                        </span>
                      )}
                    </td>
                    <td className="px-5 py-3.5">
                      <StatusPill status={row.status} />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
};

const KpiCard: React.FC<{
  label: string;
  value: string;
  subtext: string;
  icon: React.ReactNode;
  accent: string;
}> = ({ label, value, subtext, icon, accent }) => (
  <div className="rounded-2xl border border-emerald-100 bg-white p-5 shadow-xs">
    <div className="flex items-center justify-between">
      <span className="text-xs font-bold uppercase tracking-wide text-gray-500">{label}</span>
      <div className={`flex h-9 w-9 items-center justify-center rounded-xl ${accent}`}>{icon}</div>
    </div>
    <p className="mt-3 text-3xl font-black text-gray-900">{value}</p>
    <p className="mt-1 text-xs text-gray-500">{subtext}</p>
  </div>
);

export const StatusPill: React.FC<{ status: string }> = ({ status }) => {
  if (status === 'delivered') {
    return (
      <span className="inline-flex items-center gap-1 rounded-full bg-emerald-50 px-2.5 py-0.5 text-xs font-bold text-emerald-800 border border-emerald-200">
        Delivered
      </span>
    );
  }
  if (status === 'retake_required') {
    return (
      <span className="inline-flex items-center gap-1 rounded-full bg-amber-50 px-2.5 py-0.5 text-xs font-bold text-amber-800 border border-amber-200">
        Retake Needed
      </span>
    );
  }
  return (
    <span className="inline-flex items-center gap-1 rounded-full bg-red-50 px-2.5 py-0.5 text-xs font-bold text-red-700 border border-red-200">
      Failed
    </span>
  );
};
