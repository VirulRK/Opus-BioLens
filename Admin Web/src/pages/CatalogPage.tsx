import React, { useMemo, useState } from 'react';
import {
  AlertCircle,
  BookOpen,
  CheckCircle2,
  Edit3,
  Link2,
  Plus,
  Search,
  Sparkles,
  Trash2,
  X,
} from 'lucide-react';
import { useAdmin } from '../context/AdminContext';
import { Badge, ConfirmAuditModal, PageHeader, formatRelativeDate } from '../components/ui/SharedUI';
import type { BiomarkerCatalogEntry } from '../types/admin';

const CATEGORIES = [
  'Glycemic',
  'Lipid Profile',
  'Complete Blood Count (CBC)',
  'Liver Function (LFT)',
  'Renal Function (RFT)',
  'Thyroid Panel',
  'Vitamins & Electrolytes',
];

export function CatalogPage() {
  const {
    catalog,
    unmatched,
    upsertCatalogEntry,
    deleteCatalogEntry,
    mapUnmatchedToCatalog,
    dismissUnmatched,
  } = useAdmin();

  const [activeTab, setActiveTab] = useState<'dictionary' | 'unmatched'>('dictionary');
  const [search, setSearch] = useState('');
  const [categoryFilter, setCategoryFilter] = useState<string>('all');

  // Editor modal state
  const [editing, setEditing] = useState<BiomarkerCatalogEntry | null>(null);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);
  const [synonymInput, setSynonymInput] = useState('');
  const [form, setForm] = useState({
    canonical_key: '',
    display_name: '',
    loinc_code: '',
    category: 'Glycemic',
    default_unit: 'mg/dL',
    ref_min: '',
    ref_max: '',
    synonyms: [] as string[],
    convUnit: '',
    convFactor: '',
    unit_conversions: {} as Record<string, number>,
  });

  // Unmatched target selection per item
  const [targetMap, setTargetMap] = useState<Record<string, string>>({});
  const [deleteTarget, setDeleteTarget] = useState<BiomarkerCatalogEntry | null>(null);

  const filteredCatalog = useMemo(() => {
    const q = search.trim().toLowerCase();
    return catalog.filter((entry) => {
      if (categoryFilter !== 'all' && entry.category !== categoryFilter) return false;
      if (!q) return true;
      return (
        entry.display_name.toLowerCase().includes(q) ||
        entry.canonical_key.toLowerCase().includes(q) ||
        entry.loinc_code.toLowerCase().includes(q) ||
        entry.synonyms.some((s) => s.toLowerCase().includes(q))
      );
    });
  }, [catalog, search, categoryFilter]);

  const openCreate = () => {
    setEditing(null);
    setFormError(null);
    setSynonymInput('');
    setForm({
      canonical_key: '',
      display_name: '',
      loinc_code: '',
      category: 'Glycemic',
      default_unit: 'mg/dL',
      ref_min: '',
      ref_max: '',
      synonyms: [],
      convUnit: '',
      convFactor: '',
      unit_conversions: {},
    });
    setIsModalOpen(true);
  };

  const openEdit = (entry: BiomarkerCatalogEntry) => {
    setEditing(entry);
    setFormError(null);
    setSynonymInput('');
    setForm({
      canonical_key: entry.canonical_key,
      display_name: entry.display_name,
      loinc_code: entry.loinc_code,
      category: entry.category,
      default_unit: entry.default_unit,
      ref_min: entry.ref_min !== null ? String(entry.ref_min) : '',
      ref_max: entry.ref_max !== null ? String(entry.ref_max) : '',
      synonyms: [...entry.synonyms],
      convUnit: '',
      convFactor: '',
      unit_conversions: { ...entry.unit_conversions },
    });
    setIsModalOpen(true);
  };

  const addSynonymChip = () => {
    const clean = synonymInput.trim();
    if (!clean) return;
    if (form.synonyms.some((s) => s.toLowerCase() === clean.toLowerCase())) {
      setSynonymInput('');
      return;
    }
    setForm((prev) => ({ ...prev, synonyms: [...prev.synonyms, clean] }));
    setSynonymInput('');
    setFormError(null);
  };

  const handleSave = (e: React.FormEvent) => {
    e.preventDefault();
    setFormError(null);
    const res = upsertCatalogEntry({
      _id: editing?._id,
      canonical_key: form.canonical_key.trim().toLowerCase().replace(/\s+/g, '_'),
      display_name: form.display_name.trim(),
      loinc_code: form.loinc_code.trim(),
      category: form.category,
      default_unit: form.default_unit.trim(),
      ref_min: form.ref_min.trim() === '' ? null : Number(form.ref_min),
      ref_max: form.ref_max.trim() === '' ? null : Number(form.ref_max),
      synonyms: form.synonyms,
      unit_conversions: form.unit_conversions,
    });
    if (!res.ok) {
      setFormError(res.error ?? 'Could not save biomarker.');
      return;
    }
    setIsModalOpen(false);
  };

  return (
    <div>
      <PageHeader
        title="Biomarker Clinical Dictionary"
        subtitle="Standardize Sri Lankan lab report terminology (LOINC codes, unit conversions, and lab synonyms) powering OCR normalization and multi-lab trends."
        action={
          <button
            onClick={openCreate}
            className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-[#1B5E20] hover:bg-[#144517] text-white text-sm font-bold shadow-xs cursor-pointer"
          >
            <Plus className="w-4 h-4" />
            Add Biomarker
          </button>
        }
      />

      {/* Tabs */}
      <div className="flex items-center gap-2 mb-5">
        <button
          onClick={() => setActiveTab('dictionary')}
          className={`px-4 py-2.5 rounded-xl text-sm font-bold inline-flex items-center gap-2 cursor-pointer transition-colors ${
            activeTab === 'dictionary'
              ? 'bg-[#1B5E20] text-white shadow-xs'
              : 'bg-white border border-[#E5E7EB] text-[#4B5563] hover:bg-[#F3F4F6]'
          }`}
        >
          <BookOpen className="w-4 h-4" />
          Reference Dictionary ({catalog.length})
        </button>
        <button
          onClick={() => setActiveTab('unmatched')}
          className={`px-4 py-2.5 rounded-xl text-sm font-bold inline-flex items-center gap-2 cursor-pointer transition-colors ${
            activeTab === 'unmatched'
              ? 'bg-[#1B5E20] text-white shadow-xs'
              : 'bg-white border border-[#E5E7EB] text-[#4B5563] hover:bg-[#F3F4F6]'
          }`}
        >
          <Sparkles className="w-4 h-4" />
          Unmatched OCR Queue
          {unmatched.length > 0 && (
            <span className="px-2 py-0.5 rounded-full text-xs font-extrabold bg-[#FEF3C7] text-[#B45309]">
              {unmatched.length}
            </span>
          )}
        </button>
      </div>

      {activeTab === 'dictionary' ? (
        <>
          <div className="bg-white rounded-2xl p-4 border border-[#E5E7EB] mb-5 flex flex-col md:flex-row md:items-center justify-between gap-3">
            <select
              value={categoryFilter}
              onChange={(e) => setCategoryFilter(e.target.value)}
              className="rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3.5 py-2 text-sm text-[#111827]"
            >
              <option value="all">All Clinical Categories ({catalog.length})</option>
              {CATEGORIES.map((c) => (
                <option key={c} value={c}>
                  {c}
                </option>
              ))}
            </select>

            <div className="relative w-full md:w-80">
              <Search className="w-4 h-4 text-[#9CA3AF] absolute left-3.5 top-1/2 -translate-y-1/2" />
              <input
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="Search biomarker, LOINC, or synonym (e.g. FBS, SGPT)..."
                className="w-full pl-10 pr-3.5 py-2 rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] text-sm"
              />
            </div>
          </div>

          <div className="bg-white rounded-2xl border border-[#E5E7EB] overflow-hidden">
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse">
                <thead>
                  <tr className="bg-[#F9FAF8] border-b border-[#E5E7EB] text-[11px] font-extrabold uppercase tracking-wider text-[#6B7280]">
                    <th className="py-3.5 px-5">Biomarker &amp; Key</th>
                    <th className="py-3.5 px-4">LOINC</th>
                    <th className="py-3.5 px-4">Category</th>
                    <th className="py-3.5 px-4">Ref Range</th>
                    <th className="py-3.5 px-4">Sri Lankan Lab Synonyms</th>
                    <th className="py-3.5 px-5 text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#F3F4F6] text-sm">
                  {filteredCatalog.map((entry) => (
                    <tr key={entry._id} className="hover:bg-[#F9FAFB]">
                      <td className="py-4 px-5">
                        <p className="font-bold text-[#111827]">{entry.display_name}</p>
                        <code className="font-mono text-[11px] text-[#1B5E20] bg-[#E8F5E9] px-1.5 py-0.5 rounded">
                          {entry.canonical_key}
                        </code>
                      </td>
                      <td className="py-4 px-4 font-mono text-xs font-semibold text-[#374151]">
                        {entry.loinc_code}
                      </td>
                      <td className="py-4 px-4">
                        <Badge variant="neutral">{entry.category}</Badge>
                      </td>
                      <td className="py-4 px-4 text-xs font-semibold text-[#374151]">
                        {entry.ref_min ?? '—'} – {entry.ref_max ?? '—'}{' '}
                        <span className="text-[#6B7280]">{entry.default_unit}</span>
                      </td>
                      <td className="py-4 px-4">
                        <div className="flex flex-wrap gap-1.5 max-w-md">
                          {entry.synonyms.map((syn) => (
                            <span
                              key={syn}
                              className="px-2 py-0.5 rounded-lg bg-[#F3F4F6] border border-[#E5E7EB] text-[11px] font-medium text-[#374151]"
                            >
                              {syn}
                            </span>
                          ))}
                        </div>
                      </td>
                      <td className="py-4 px-5 text-right">
                        <div className="inline-flex items-center gap-1.5">
                          <button
                            onClick={() => openEdit(entry)}
                            className="p-2 rounded-lg text-[#4B5563] hover:bg-[#E8F5E9] hover:text-[#1B5E20] cursor-pointer"
                            title="Edit biomarker & synonyms"
                          >
                            <Edit3 className="w-4 h-4" />
                          </button>
                          <button
                            onClick={() => setDeleteTarget(entry)}
                            className="p-2 rounded-lg text-[#4B5563] hover:bg-[#FEE2E2] hover:text-[#DC2626] cursor-pointer"
                            title="Delete entry"
                          >
                            <Trash2 className="w-4 h-4" />
                          </button>
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </>
      ) : (
        <div className="space-y-3">
          <div className="p-4 rounded-2xl bg-[#FFFBEB] border border-[#FDE68A] text-xs text-[#92400E] leading-relaxed">
            <span className="font-extrabold">How this queue works:</span> When Azure Document Intelligence or
            PyMuPDF extracts a biomarker label that does not yet match <code className="font-mono">biomarker_catalog</code>,
            it surfaces here (strictly anonymized—zero patient data). Mapping it appends the synonym immediately so
            future lab uploads standardize automatically.
          </div>

          {unmatched.length === 0 ? (
            <div className="bg-white rounded-2xl p-12 border border-[#E5E7EB] text-center">
              <CheckCircle2 className="w-10 h-10 text-[#16A34A] mx-auto mb-3" />
              <h3 className="text-base font-extrabold text-[#111827]">All OCR Biomarker Labels Matched!</h3>
              <p className="text-sm text-[#6B7280] mt-1">
                There are no unrecognized Sri Lankan lab names awaiting synonym mapping.
              </p>
            </div>
          ) : (
            unmatched.map((item) => {
              const selectedTarget = targetMap[item._id] ?? item.suggested_canonical_key;
              return (
                <div
                  key={item._id}
                  className="bg-white rounded-2xl p-5 border border-[#E5E7EB] flex flex-col lg:flex-row lg:items-center justify-between gap-4"
                >
                  <div>
                    <div className="flex items-center gap-2 flex-wrap">
                      <span className="text-base font-extrabold text-[#111827]">"{item.raw_name}"</span>
                      <Badge variant="warning">{item.occurrences} OCR hits</Badge>
                      <Badge variant="neutral">Unit: {item.sample_unit}</Badge>
                    </div>
                    <p className="text-xs text-[#6B7280] mt-1">
                      Observed on reports from <span className="font-semibold text-[#374151]">{item.lab_source}</span>{' '}
                      · Last seen {formatRelativeDate(item.last_seen_at)}
                    </p>
                  </div>

                  <div className="flex items-center gap-2 flex-wrap">
                    <select
                      value={selectedTarget}
                      onChange={(e) => setTargetMap({ ...targetMap, [item._id]: e.target.value })}
                      className="rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3 py-2 text-xs font-semibold text-[#111827]"
                    >
                      {catalog.map((c) => (
                        <option key={c.canonical_key} value={c.canonical_key}>
                          {c.display_name} ({c.canonical_key})
                        </option>
                      ))}
                    </select>
                    <button
                      onClick={() => mapUnmatchedToCatalog(item._id, selectedTarget)}
                      className="px-3.5 py-2 rounded-xl bg-[#1B5E20] hover:bg-[#144517] text-white text-xs font-bold inline-flex items-center gap-1.5 cursor-pointer"
                    >
                      <Link2 className="w-3.5 h-3.5" />
                      Map as Synonym
                    </button>
                    <button
                      onClick={() => dismissUnmatched(item._id)}
                      className="px-3 py-2 rounded-xl border border-[#E5E7EB] text-xs font-semibold text-[#6B7280] hover:bg-[#F3F4F6] cursor-pointer"
                    >
                      Dismiss
                    </button>
                  </div>
                </div>
              );
            })
          )}
        </div>
      )}

      {/* Create / Edit Biomarker Modal */}
      {isModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/45">
          <div className="bg-white rounded-2xl shadow-2xl max-w-2xl w-full border border-[#E5E7EB] max-h-[90vh] overflow-y-auto">
            <div className="px-6 py-4 border-b border-[#E5E7EB] flex items-center justify-between bg-[#F9FAF8] sticky top-0">
              <h3 className="text-base font-extrabold text-[#111827]">
                {editing ? `Edit ${editing.display_name}` : 'Add Canonical Biomarker'}
              </h3>
              <button onClick={() => setIsModalOpen(false)} className="p-1 text-[#6B7280] hover:text-[#111827]">
                <X className="w-5 h-5" />
              </button>
            </div>

            <form onSubmit={handleSave} className="p-6 space-y-4">
              {formError && (
                <div className="p-3.5 rounded-xl bg-[#FEE2E2] border border-[#FECACA] text-xs font-bold text-[#B91C1C] flex items-center gap-2">
                  <AlertCircle className="w-4 h-4 shrink-0" />
                  {formError}
                </div>
              )}

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block text-xs font-bold text-[#374151] mb-1">Display Name *</label>
                  <input
                    required
                    value={form.display_name}
                    onChange={(e) => setForm({ ...form, display_name: e.target.value })}
                    placeholder="e.g. Fasting Blood Glucose"
                    className="w-full rounded-xl border border-[#D1D5DB] px-3.5 py-2 text-sm"
                  />
                </div>
                <div>
                  <label className="block text-xs font-bold text-[#374151] mb-1">
                    Canonical Key (snake_case) *
                  </label>
                  <input
                    required
                    disabled={Boolean(editing)}
                    value={form.canonical_key}
                    onChange={(e) => setForm({ ...form, canonical_key: e.target.value })}
                    placeholder="fasting_glucose"
                    className="w-full rounded-xl border border-[#D1D5DB] px-3.5 py-2 text-sm font-mono disabled:bg-[#F3F4F6]"
                  />
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                <div>
                  <label className="block text-xs font-bold text-[#374151] mb-1">LOINC Code *</label>
                  <input
                    required
                    value={form.loinc_code}
                    onChange={(e) => setForm({ ...form, loinc_code: e.target.value })}
                    placeholder="1558-6"
                    className="w-full rounded-xl border border-[#D1D5DB] px-3.5 py-2 text-sm font-mono"
                  />
                </div>
                <div>
                  <label className="block text-xs font-bold text-[#374151] mb-1">Category</label>
                  <select
                    value={form.category}
                    onChange={(e) => setForm({ ...form, category: e.target.value })}
                    className="w-full rounded-xl border border-[#D1D5DB] px-3 py-2 text-sm bg-white"
                  >
                    {CATEGORIES.map((c) => (
                      <option key={c} value={c}>
                        {c}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="block text-xs font-bold text-[#374151] mb-1">Canonical Unit *</label>
                  <input
                    required
                    value={form.default_unit}
                    onChange={(e) => setForm({ ...form, default_unit: e.target.value })}
                    placeholder="mg/dL"
                    className="w-full rounded-xl border border-[#D1D5DB] px-3.5 py-2 text-sm"
                  />
                </div>
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="block text-xs font-bold text-[#374151] mb-1">Default Ref Min</label>
                  <input
                    type="number"
                    step="any"
                    value={form.ref_min}
                    onChange={(e) => setForm({ ...form, ref_min: e.target.value })}
                    placeholder="70"
                    className="w-full rounded-xl border border-[#D1D5DB] px-3.5 py-2 text-sm"
                  />
                </div>
                <div>
                  <label className="block text-xs font-bold text-[#374151] mb-1">Default Ref Max</label>
                  <input
                    type="number"
                    step="any"
                    value={form.ref_max}
                    onChange={(e) => setForm({ ...form, ref_max: e.target.value })}
                    placeholder="99"
                    className="w-full rounded-xl border border-[#D1D5DB] px-3.5 py-2 text-sm"
                  />
                </div>
              </div>

              {/* Synonyms Chip Editor */}
              <div>
                <label className="block text-xs font-bold text-[#374151] mb-1">
                  Sri Lankan Lab Synonyms (Duplicate-checked globally)
                </label>
                <div className="flex gap-2">
                  <input
                    value={synonymInput}
                    onChange={(e) => setSynonymInput(e.target.value)}
                    onKeyDown={(e) => {
                      if (e.key === 'Enter') {
                        e.preventDefault();
                        addSynonymChip();
                      }
                    }}
                    placeholder="Type alias (e.g. FBS, SGPT) and press Add..."
                    className="flex-1 rounded-xl border border-[#D1D5DB] px-3.5 py-2 text-sm"
                  />
                  <button
                    type="button"
                    onClick={addSynonymChip}
                    className="px-4 py-2 rounded-xl bg-[#E8F5E9] hover:bg-[#D1FAE5] text-[#1B5E20] text-xs font-bold cursor-pointer"
                  >
                    + Add
                  </button>
                </div>
                <div className="flex flex-wrap gap-1.5 mt-2.5">
                  {form.synonyms.map((syn) => (
                    <span
                      key={syn}
                      className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg bg-[#F3FAF5] border border-[#BBF7D0] text-xs font-semibold text-[#166534]"
                    >
                      {syn}
                      <button
                        type="button"
                        onClick={() =>
                          setForm({ ...form, synonyms: form.synonyms.filter((s) => s !== syn) })
                        }
                        className="hover:text-[#DC2626] cursor-pointer"
                      >
                        <X className="w-3 h-3" />
                      </button>
                    </span>
                  ))}
                </div>
              </div>

              <div className="flex justify-end gap-2.5 pt-2">
                <button
                  type="button"
                  onClick={() => setIsModalOpen(false)}
                  className="px-4 py-2 rounded-xl text-sm font-semibold text-[#4B5563] hover:bg-[#F3F4F6]"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="px-5 py-2 rounded-xl bg-[#1B5E20] hover:bg-[#144517] text-white text-sm font-bold cursor-pointer"
                >
                  {editing ? 'Save Changes' : 'Create Biomarker'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      <ConfirmAuditModal
        open={Boolean(deleteTarget)}
        onClose={() => setDeleteTarget(null)}
        onConfirm={(reason) => {
          if (deleteTarget) deleteCatalogEntry(deleteTarget._id, reason);
        }}
        title={`Delete "${deleteTarget?.display_name}"?`}
        description="Removing a canonical biomarker may prevent future OCR normalization for matching lab lines. Historical reports remain intact."
        confirmLabel="Delete Biomarker"
        tone="danger"
        requireReason={true}
      />
    </div>
  );
}
