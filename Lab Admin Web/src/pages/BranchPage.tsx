import React, { useState } from 'react';
import { Building2, Save, ShieldCheck } from 'lucide-react';
import { useLab } from '../context/LabContext';

export const BranchPage: React.FC = () => {
  const { branch, saveBranch } = useLab();
  const [branchName, setBranchName] = useState(branch.branch_name);
  const [address, setAddress] = useState(branch.address);
  const [phone, setPhone] = useState(branch.phone);
  const [email, setEmail] = useState(branch.email);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (branchName.trim().length < 2 || address.trim().length < 4) {
      setError('Branch name and address are required.');
      return;
    }
    setError(null);
    setSaving(true);
    try {
      await saveBranch({
        branch_name: branchName.trim(),
        address: address.trim(),
        phone: phone.trim(),
        email: email.trim(),
      });
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="max-w-2xl space-y-6">
      <div>
        <h1 className="text-2xl font-extrabold tracking-tight text-forest">Lab Branch Profile</h1>
        <p className="mt-1 text-sm text-gray-500">
          Verified partner laboratory details attached to every report delivered to patients.
        </p>
      </div>

      <div className="flex items-center justify-between rounded-2xl border border-mint-border bg-mint-soft p-5">
        <div className="flex items-center gap-3">
          <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-forest text-white">
            <Building2 className="h-5 w-5" />
          </div>
          <div>
            <p className="text-base font-extrabold text-gray-900">{branch.lab_name}</p>
            <p className="font-mono text-xs text-gray-600">
              Accreditation: {branch.accreditation_no}
            </p>
          </div>
        </div>
        <span className="inline-flex items-center gap-1.5 rounded-full bg-emerald-100 px-3 py-1 text-xs font-extrabold text-emerald-900">
          <ShieldCheck className="h-4 w-4" />
          {branch.verification_status.toUpperCase()}
        </span>
      </div>

      <form
        onSubmit={handleSubmit}
        className="space-y-4 rounded-2xl border border-emerald-100 bg-white p-6 shadow-xs"
      >
        {error && (
          <div className="rounded-xl border border-red-200 bg-red-50 px-3.5 py-2.5 text-xs font-semibold text-red-700">
            {error}
          </div>
        )}

        <div>
          <label htmlFor="branch-name" className="block text-xs font-bold text-gray-700">
            Branch Name
          </label>
          <input
            id="branch-name"
            type="text"
            value={branchName}
            onChange={(e) => setBranchName(e.target.value)}
            className="mt-1 w-full rounded-xl border border-gray-200 px-3.5 py-2.5 text-sm focus:border-forest focus:outline-none"
          />
        </div>

        <div>
          <label htmlFor="branch-address" className="block text-xs font-bold text-gray-700">
            Branch Address
          </label>
          <input
            id="branch-address"
            type="text"
            value={address}
            onChange={(e) => setAddress(e.target.value)}
            className="mt-1 w-full rounded-xl border border-gray-200 px-3.5 py-2.5 text-sm focus:border-forest focus:outline-none"
          />
        </div>

        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <div>
            <label htmlFor="branch-phone" className="block text-xs font-bold text-gray-700">
              Lab Hotline
            </label>
            <input
              id="branch-phone"
              type="text"
              value={phone}
              onChange={(e) => setPhone(e.target.value)}
              className="mt-1 w-full rounded-xl border border-gray-200 px-3.5 py-2.5 text-sm focus:border-forest focus:outline-none"
            />
          </div>
          <div>
            <label htmlFor="branch-email" className="block text-xs font-bold text-gray-700">
              Lab Reports Email
            </label>
            <input
              id="branch-email"
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="mt-1 w-full rounded-xl border border-gray-200 px-3.5 py-2.5 text-sm focus:border-forest focus:outline-none"
            />
          </div>
        </div>

        <div className="flex justify-end pt-2">
          <button
            type="submit"
            disabled={saving}
            className="inline-flex items-center gap-2 rounded-xl bg-forest px-5 py-2.5 text-sm font-bold text-white shadow-sm hover:bg-forest-dark disabled:opacity-50"
          >
            <Save className="h-4 w-4" />
            {saving ? 'Saving...' : 'Save Branch Details'}
          </button>
        </div>
      </form>
    </div>
  );
};
