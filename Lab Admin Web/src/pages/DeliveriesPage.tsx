import React, { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { Eye, FileUp, Search, X } from 'lucide-react';
import { BiomarkerRangeBar } from '../components/BiomarkerRangeBar';
import { useLab } from '../context/LabContext';
import type { DeliveryStatus, LabDeliveryRecord } from '../types/lab';
import { filterDeliveries } from '../utils/labMetrics';
import { StatusPill } from './DashboardPage';

const STATUS_TABS: Array<{ value: DeliveryStatus | 'all'; label: string }> = [
  { value: 'all', label: 'All' },
  { value: 'delivered', label: 'Delivered' },
  { value: 'retake_required', label: 'Retake Needed' },
  { value: 'failed', label: 'Failed' },
];

export const DeliveriesPage: React.FC = () => {
  const { deliveries } = useLab();
  const [statusFilter, setStatusFilter] = useState<DeliveryStatus | 'all'>('all');
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedRecord, setSelectedRecord] = useState<LabDeliveryRecord | null>(null);

  const filtered = useMemo(
    () => filterDeliveries(deliveries, statusFilter, searchQuery),
    [deliveries, statusFilter, searchQuery]
  );

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-extrabold tracking-tight text-forest">Delivery History</h1>
          <p className="mt-0.5 text-sm text-gray-500">
            Track every verified report pushed to BioLens patients and inspect extracted biomarkers.
          </p>
        </div>
        <Link
          to="/upload"
          className="inline-flex items-center gap-2 rounded-xl bg-forest px-4 py-2.5 text-sm font-bold text-white shadow-sm hover:bg-forest-dark"
        >
          <FileUp className="h-4 w-4" />
          Push New Report
        </Link>
      </div>

      {/* Search + Status Filter Bar */}
      <div className="flex flex-col gap-3 rounded-2xl border border-emerald-100 bg-white p-4 sm:flex-row sm:items-center sm:justify-between">
        <div className="relative flex-1 max-w-md">
          <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
          <input
            type="text"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            placeholder="Search by mobile number, patient name, report title, or file..."
            className="w-full rounded-xl border border-gray-200 py-2 pl-9 pr-3 text-sm focus:border-forest focus:outline-none"
          />
        </div>
        <div className="flex flex-wrap gap-1.5">
          {STATUS_TABS.map((tab) => (
            <button
              key={tab.value}
              type="button"
              onClick={() => setStatusFilter(tab.value)}
              className={`rounded-xl px-3.5 py-1.5 text-xs font-bold transition ${
                statusFilter === tab.value
                  ? 'bg-forest text-white'
                  : 'bg-gray-100 text-gray-600 hover:bg-mint hover:text-forest'
              }`}
            >
              {tab.label}
            </button>
          ))}
        </div>
      </div>

      {/* Deliveries Table */}
      <div className="overflow-hidden rounded-2xl border border-emerald-100 bg-white shadow-xs">
        {filtered.length === 0 ? (
          <div className="px-6 py-12 text-center text-sm font-semibold text-gray-500">
            No deliveries match the current filter.
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-left text-sm">
              <thead className="bg-gray-50/80 text-xs font-bold uppercase text-gray-500">
                <tr>
                  <th className="px-5 py-3">Patient</th>
                  <th className="px-5 py-3">Report &amp; File</th>
                  <th className="px-5 py-3">Test Date</th>
                  <th className="px-5 py-3">Markers</th>
                  <th className="px-5 py-3">Status</th>
                  <th className="px-5 py-3 text-right">Details</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-100">
                {filtered.map((row) => (
                  <tr key={row.id} className="hover:bg-mint-soft/40">
                    <td className="px-5 py-3.5">
                      <p className="font-mono font-bold text-gray-900">{row.patient_mobile}</p>
                      {row.patient_name && (
                        <p className="text-xs text-gray-500">{row.patient_name}</p>
                      )}
                    </td>
                    <td className="px-5 py-3.5">
                      <p className="font-semibold text-gray-800">{row.report_title}</p>
                      <p className="text-xs text-gray-400">{row.filename}</p>
                    </td>
                    <td className="px-5 py-3.5 font-mono text-xs text-gray-600">{row.test_date}</td>
                    <td className="px-5 py-3.5 text-xs font-semibold text-gray-700">
                      {row.biomarker_count}
                      {row.abnormal_count > 0 && (
                        <span className="ml-1.5 text-red-600">({row.abnormal_count} flagged)</span>
                      )}
                    </td>
                    <td className="px-5 py-3.5">
                      <StatusPill status={row.status} />
                    </td>
                    <td className="px-5 py-3.5 text-right">
                      <button
                        type="button"
                        onClick={() => setSelectedRecord(row)}
                        className="inline-flex items-center gap-1 rounded-lg border border-emerald-200 bg-mint-soft px-2.5 py-1 text-xs font-bold text-forest hover:bg-mint"
                      >
                        <Eye className="h-3.5 w-3.5" />
                        Inspect
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {/* Biomarker Preview Slide-Over Modal */}
      {selectedRecord && (
        <div
          className="fixed inset-0 z-40 flex items-center justify-end bg-black/35 backdrop-blur-[1px]"
          onClick={() => setSelectedRecord(null)}
        >
          <div
            className="flex h-full w-full max-w-xl flex-col bg-white p-6 shadow-2xl overflow-y-auto"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-3 border-b border-gray-100 pb-4">
              <div>
                <p className="text-xs font-bold uppercase text-forest">
                  {selectedRecord.patient_name
                    ? `${selectedRecord.patient_name} · ${selectedRecord.patient_mobile}`
                    : selectedRecord.patient_mobile}{' '}
                  · {selectedRecord.test_date}
                </p>
                <h2 className="mt-1 text-lg font-extrabold text-gray-900">
                  {selectedRecord.report_title}
                </h2>
                <p className="text-xs text-gray-500">{selectedRecord.filename}</p>
              </div>
              <button
                type="button"
                onClick={() => setSelectedRecord(null)}
                className="rounded-lg p-1.5 text-gray-500 hover:bg-gray-100"
                aria-label="Close details"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <div className="mt-4 space-y-3">
              <div className="flex items-center gap-2">
                <StatusPill status={selectedRecord.status} />
                {selectedRecord.notes && (
                  <span className="text-xs font-medium text-amber-800">{selectedRecord.notes}</span>
                )}
              </div>

              {selectedRecord.biomarkers.length === 0 ? (
                <div className="rounded-xl border border-gray-200 bg-gray-50 p-4 text-xs text-gray-600">
                  No extracted biomarkers recorded for this entry.
                </div>
              ) : (
                <div className="grid grid-cols-1 gap-3">
                  {selectedRecord.biomarkers.map((bio, idx) => (
                    <BiomarkerRangeBar
                      key={`${bio.canonical_key || bio.name}_${idx}`}
                      biomarker={bio}
                    />
                  ))}
                </div>
              )}
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
