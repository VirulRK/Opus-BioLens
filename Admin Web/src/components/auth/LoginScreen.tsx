import React, { useState } from 'react';
import { ArrowRight, Lock, Mail, ShieldCheck, Sparkles } from 'lucide-react';
import { useAdmin } from '../../context/AdminContext';

export function LoginScreen() {
  const { signIn } = useAdmin();
  const [email, setEmail] = useState('admin@biolens.lk');
  const [password, setPassword] = useState('admin123');
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setLoading(true);
    const res = await signIn(email, password);
    setLoading(false);
    if (!res.ok) setError(res.error ?? 'Sign-in failed.');
  };

  return (
    <div className="min-h-screen bg-[#F9FAFB] flex items-center justify-center p-6">
      <div className="w-full max-w-4xl grid grid-cols-1 lg:grid-cols-5 bg-white rounded-3xl shadow-xl border border-[#E5E7EB] overflow-hidden">
        {/* Left Brand Panel */}
        <div className="lg:col-span-2 bg-gradient-to-br from-[#144517] via-[#1B5E20] to-[#0E7A50] p-8 text-white flex flex-col justify-between">
          <div>
            <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-white/15 text-xs font-semibold tracking-wide backdrop-blur-sm">
              <ShieldCheck className="w-4 h-4 text-[#6EE7B7]" />
              PDPA Governance Portal
            </div>
            <h1 className="text-3xl font-black tracking-tight mt-6">BioLens</h1>
            <p className="text-sm font-semibold text-[#A7F3D0] mt-1">System Administration</p>
            <p className="text-sm text-white/80 mt-4 leading-relaxed">
              Centralized platform governance for diagnostic laboratories, clinical biomarker dictionaries,
              user identities, support operations, and immutable PDPA audit trails.
            </p>
          </div>

          <div className="mt-8 space-y-3 text-xs text-white/85">
            <div className="p-3.5 rounded-2xl bg-white/10 border border-white/15">
              <p className="font-bold text-[#D1FAE5]">Zero-PII Admin Boundary</p>
              <p className="mt-1 text-white/75 leading-relaxed">
                System Admins govern metadata, lab verification, and compliance logs—never private patient
                lab values or AI chat transcripts.
              </p>
            </div>
            <p className="text-[11px] text-white/60">
              Team Opus (Group 32) · University of Moratuwa · biolens Atlas
            </p>
          </div>
        </div>

        {/* Right Form Panel */}
        <div className="lg:col-span-3 p-8 sm:p-10 flex flex-col justify-center">
          <div>
            <h2 className="text-2xl font-extrabold text-[#111827] tracking-tight">Administrator Sign In</h2>
            <p className="text-sm text-[#6B7280] mt-1">
              Restricted exclusively to active <code className="font-mono text-xs bg-[#F3F4F6] px-1.5 py-0.5 rounded">system_admin</code> accounts.
            </p>
          </div>

          <form onSubmit={handleSubmit} className="mt-6 space-y-4">
            <div>
              <label className="block text-xs font-bold text-[#374151] uppercase tracking-wide mb-1.5">
                Admin Email or Username
              </label>
              <div className="relative">
                <Mail className="w-4 h-4 text-[#9CA3AF] absolute left-3.5 top-1/2 -translate-y-1/2" />
                <input
                  type="text"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  className="w-full pl-10 pr-4 py-2.5 rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] text-sm text-[#111827] focus:outline-none focus:ring-2 focus:ring-[#1B5E20]/25 focus:border-[#1B5E20]"
                  placeholder="admin@biolens.lk"
                />
              </div>
            </div>

            <div>
              <label className="block text-xs font-bold text-[#374151] uppercase tracking-wide mb-1.5">
                Password
              </label>
              <div className="relative">
                <Lock className="w-4 h-4 text-[#9CA3AF] absolute left-3.5 top-1/2 -translate-y-1/2" />
                <input
                  type="password"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  className="w-full pl-10 pr-4 py-2.5 rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] text-sm text-[#111827] focus:outline-none focus:ring-2 focus:ring-[#1B5E20]/25 focus:border-[#1B5E20]"
                  placeholder="••••••••"
                />
              </div>
            </div>

            {error && (
              <div className="p-3 rounded-xl bg-[#FEE2E2] border border-[#FECACA] text-xs font-semibold text-[#B91C1C]">
                {error}
              </div>
            )}

            <button
              type="submit"
              disabled={loading}
              className="w-full py-3 px-4 rounded-xl bg-[#1B5E20] hover:bg-[#144517] text-white font-bold text-sm flex items-center justify-center gap-2 shadow-sm transition-colors cursor-pointer disabled:opacity-60"
            >
              {loading ? 'Verifying RBAC Session...' : 'Sign In to Admin Portal'}
              <ArrowRight className="w-4 h-4" />
            </button>
          </form>

          <div className="mt-6 p-4 rounded-2xl bg-[#E8F5E9]/70 border border-[#A7F3D0]">
            <div className="flex items-center gap-2 text-xs font-extrabold text-[#1B5E20]">
              <Sparkles className="w-4 h-4" />
              Ready-to-Use Demo Credentials
            </div>
            <p className="text-xs text-[#374151] mt-1.5 leading-relaxed">
              Pre-filled with <span className="font-mono font-bold">admin@biolens.lk</span> /{' '}
              <span className="font-mono font-bold">admin123</span>. Automatically connects to your FastAPI
              backend when <span className="font-mono">VITE_API_BASE_URL</span> is running, or seamlessly runs in
              interactive Local Demo Mode with persistent storage.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}
