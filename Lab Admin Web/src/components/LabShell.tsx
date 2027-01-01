import React from 'react';
import { NavLink, Outlet } from 'react-router-dom';
import {
  Building2,
  CheckCircle2,
  ClipboardList,
  FileUp,
  FlaskConical,
  LayoutDashboard,
  LogOut,
  ShieldCheck,
  Wifi,
  WifiOff,
  X,
} from 'lucide-react';
import { useLab } from '../context/LabContext';

const NAV_ITEMS = [
  { to: '/dashboard', label: 'Dashboard', icon: LayoutDashboard },
  { to: '/upload', label: 'Push Lab Report', icon: FileUp },
  { to: '/deliveries', label: 'Delivery History', icon: ClipboardList },
  { to: '/branch', label: 'Lab Branch', icon: Building2 },
];

export const LabShell: React.FC = () => {
  const { session, branch, apiMode, logout, toasts, dismissToast } = useLab();

  return (
    <div className="flex min-h-screen bg-[#F7FAF8]">
      {/* Left Sidebar */}
      <aside className="hidden w-64 shrink-0 flex-col border-r border-emerald-100 bg-white lg:flex">
        <div className="flex items-center gap-3 border-b border-emerald-100 px-5 py-5">
          <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-forest text-white shadow-sm">
            <FlaskConical className="h-5 w-5" />
          </div>
          <div className="min-w-0">
            <p className="text-base font-extrabold tracking-tight text-forest">BioLens Lab</p>
            <p className="truncate text-xs font-medium text-gray-500">Partner Portal</p>
          </div>
        </div>

        <nav className="flex-1 space-y-1 p-3">
          {NAV_ITEMS.map(({ to, label, icon: Icon }) => (
            <NavLink
              key={to}
              to={to}
              className={({ isActive }) =>
                `flex items-center gap-3 rounded-xl px-3.5 py-2.5 text-sm font-semibold transition-colors ${
                  isActive
                    ? 'bg-forest text-white shadow-sm'
                    : 'text-gray-600 hover:bg-mint hover:text-forest'
                }`
              }
            >
              <Icon className="h-4 w-4 shrink-0" />
              <span>{label}</span>
            </NavLink>
          ))}
        </nav>

        <div className="border-t border-emerald-100 p-4">
          <div className="rounded-xl bg-mint-soft p-3 border border-mint-border">
            <div className="flex items-center gap-1.5 text-xs font-bold text-forest">
              <ShieldCheck className="h-4 w-4 shrink-0" />
              <span className="truncate">{branch.lab_name}</span>
            </div>
            <p className="mt-0.5 truncate text-[11px] text-gray-600">{branch.branch_name}</p>
            <p className="mt-1 font-mono text-[10px] text-emerald-700">
              {branch.accreditation_no} · Verified
            </p>
          </div>
          <button
            type="button"
            onClick={logout}
            className="mt-3 flex w-full items-center justify-center gap-2 rounded-xl border border-gray-200 px-3 py-2 text-xs font-semibold text-gray-600 hover:bg-gray-50 hover:text-gray-900"
          >
            <LogOut className="h-3.5 w-3.5" />
            Sign Out ({session?.staffName})
          </button>
        </div>
      </aside>

      {/* Main Content */}
      <div className="flex min-w-0 flex-1 flex-col">
        <header className="sticky top-0 z-20 flex flex-wrap items-center justify-between gap-3 border-b border-emerald-100 bg-white/95 px-6 py-3.5 backdrop-blur">
          <div className="flex items-center gap-2 lg:hidden">
            <FlaskConical className="h-5 w-5 text-forest" />
            <span className="text-sm font-extrabold text-forest">BioLens Lab</span>
          </div>

          <div className="hidden items-center gap-2 lg:flex">
            <CheckCircle2 className="h-4 w-4 text-emerald-600" />
            <span className="text-sm font-semibold text-gray-700">
              {branch.lab_name} — <span className="text-gray-500">{branch.branch_name}</span>
            </span>
          </div>

          <div className="flex items-center gap-3">
            <span
              className={`inline-flex items-center gap-1.5 rounded-full px-3 py-1 text-xs font-bold ${
                apiMode === 'live'
                  ? 'bg-emerald-50 text-emerald-800 border border-emerald-200'
                  : 'bg-amber-50 text-amber-800 border border-amber-200'
              }`}
            >
              {apiMode === 'live' ? (
                <>
                  <Wifi className="h-3.5 w-3.5" />
                  Live API Connected
                </>
              ) : (
                <>
                  <WifiOff className="h-3.5 w-3.5" />
                  Demo Mode (Local Preview)
                </>
              )}
            </span>
          </div>
        </header>

        {/* Mobile Nav Bar */}
        <nav className="flex gap-1 overflow-x-auto border-b border-emerald-100 bg-white px-3 py-2 lg:hidden">
          {NAV_ITEMS.map(({ to, label, icon: Icon }) => (
            <NavLink
              key={to}
              to={to}
              className={({ isActive }) =>
                `inline-flex shrink-0 items-center gap-1.5 rounded-lg px-3 py-1.5 text-xs font-semibold ${
                  isActive ? 'bg-forest text-white' : 'text-gray-600 hover:bg-mint'
                }`
              }
            >
              <Icon className="h-3.5 w-3.5" />
              {label}
            </NavLink>
          ))}
        </nav>

        <main className="mx-auto w-full max-w-6xl flex-1 p-5 sm:p-7 animate-fade-in">
          <Outlet />
        </main>
      </div>

      {/* Toast Notifications */}
      {toasts.length > 0 && (
        <div className="fixed right-4 bottom-4 z-50 flex flex-col gap-2">
          {toasts.map((t) => (
            <div
              key={t.id}
              className={`flex items-center gap-2.5 rounded-xl border px-4 py-3 text-sm font-semibold shadow-lg ${
                t.kind === 'error'
                  ? 'border-red-200 bg-red-50 text-red-800'
                  : t.kind === 'info'
                    ? 'border-amber-200 bg-amber-50 text-amber-900'
                    : 'border-emerald-200 bg-emerald-50 text-emerald-900'
              }`}
            >
              <span>{t.message}</span>
              <button
                type="button"
                onClick={() => dismissToast(t.id)}
                className="rounded p-0.5 hover:bg-black/5"
                aria-label="Dismiss notification"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
          ))}
        </div>
      )}
    </div>
  );
};
