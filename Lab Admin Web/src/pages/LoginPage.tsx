import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { FlaskConical, Lock, Mail, ShieldCheck, User } from 'lucide-react';
import { useLab } from '../context/LabContext';

export const LoginPage: React.FC = () => {
  const { login, branch } = useLab();
  const navigate = useNavigate();

  const [staffName, setStaffName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const cleanEmail = email.trim();
    if (!cleanEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(cleanEmail)) {
      setError('Please enter a valid partner laboratory email address.');
      return;
    }
    if (password.trim().length < 6) {
      setError('Password must be at least 6 characters.');
      return;
    }
    setError(null);
    login(cleanEmail, staffName.trim() || 'Lab Pathologist');
    navigate('/dashboard', { replace: true });
  };

  const handleDemoFill = () => {
    setStaffName('Dr. D.N. Senanayake');
    setEmail('staff@asirihealth.lk');
    setPassword('demo-lab-pass');
    setError(null);
  };

  return (
    <div className="flex min-h-screen items-center justify-center bg-gradient-to-br from-mint via-[#F7FAF8] to-white px-4 py-10">
      <div className="w-full max-w-md rounded-3xl border border-mint-border bg-white p-8 shadow-xl shadow-emerald-950/5">
        <div className="flex items-center gap-3">
          <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-forest text-white shadow-sm">
            <FlaskConical className="h-6 w-6" />
          </div>
          <div>
            <h1 className="text-xl font-extrabold tracking-tight text-forest">
              BioLens Lab Portal
            </h1>
            <p className="text-xs font-medium text-gray-500">
              Verified Partner Laboratory Report Delivery
            </p>
          </div>
        </div>

        <div className="mt-5 flex items-center gap-2 rounded-xl border border-mint-border bg-mint-soft px-3.5 py-2.5 text-xs font-semibold text-forest">
          <ShieldCheck className="h-4 w-4 shrink-0" />
          <span>
            {branch.lab_name} · {branch.accreditation_no}
          </span>
        </div>

        <form onSubmit={handleSubmit} className="mt-6 space-y-4" noValidate>
          {error && (
            <div className="rounded-xl border border-red-200 bg-red-50 px-3.5 py-2.5 text-xs font-semibold text-red-700">
              {error}
            </div>
          )}

          <div>
            <label htmlFor="staff-name" className="block text-xs font-bold text-gray-700">
              Lab Technician / Pathologist Name
            </label>
            <div className="relative mt-1.5">
              <User className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
              <input
                id="staff-name"
                type="text"
                value={staffName}
                onChange={(e) => setStaffName(e.target.value)}
                placeholder="e.g. Dr. D.N. Senanayake"
                className="w-full rounded-xl border border-gray-200 py-2.5 pl-9 pr-3 text-sm text-gray-900 focus:border-forest focus:outline-none"
              />
            </div>
          </div>

          <div>
            <label htmlFor="lab-email" className="block text-xs font-bold text-gray-700">
              Partner Lab Email
            </label>
            <div className="relative mt-1.5">
              <Mail className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
              <input
                id="lab-email"
                type="email"
                required
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="you@partnerlab.lk"
                className="w-full rounded-xl border border-gray-200 py-2.5 pl-9 pr-3 text-sm text-gray-900 focus:border-forest focus:outline-none"
              />
            </div>
          </div>

          <div>
            <label htmlFor="lab-password" className="block text-xs font-bold text-gray-700">
              Password
            </label>
            <div className="relative mt-1.5">
              <Lock className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
              <input
                id="lab-password"
                type="password"
                required
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="Enter staff password"
                className="w-full rounded-xl border border-gray-200 py-2.5 pl-9 pr-3 text-sm text-gray-900 focus:border-forest focus:outline-none"
              />
            </div>
          </div>

          <button
            type="submit"
            className="w-full rounded-xl bg-forest py-3 text-sm font-bold text-white shadow-sm transition hover:bg-forest-dark"
          >
            Sign In to Lab Portal
          </button>
        </form>

        <div className="mt-4 flex items-center justify-between border-t border-gray-100 pt-4">
          <span className="text-[11px] text-gray-500">Sprint 1 Preview Access</span>
          <button
            type="button"
            onClick={handleDemoFill}
            className="text-xs font-bold text-forest hover:underline"
          >
            Fill Demo Lab Staff
          </button>
        </div>
      </div>
    </div>
  );
};
