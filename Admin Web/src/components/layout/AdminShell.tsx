import React, { useState } from 'react';
import {
  Activity,
  BookOpen,
  Building2,
  CheckCircle2,
  HeadphonesIcon,
  LayoutDashboard,
  LogOut,
  Menu,
  RotateCcw,
  ShieldCheck,
  Users,
  X,
  AlertTriangle,
  Info,
} from 'lucide-react';
import { useAdmin } from '../../context/AdminContext';
import type { AdminNavSection } from '../../types/admin';

interface AdminShellProps {
  activeSection: AdminNavSection;
  onNavigate: (section: AdminNavSection) => void;
  children: React.ReactNode;
}

export function AdminShell({ activeSection, onNavigate, children }: AdminShellProps) {
  const { session, apiMode, labs, tickets, unmatched, config, toasts, dismissToast, signOut, resetDemoData } =
    useAdmin();
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  const pendingLabs = labs.filter((l) => l.status === 'pending').length;
  const openTickets = tickets.filter((t) => !t.is_resolved).length;
  const unmatchedCount = unmatched.length;

  const navItems: {
    id: AdminNavSection;
    label: string;
    icon: React.ComponentType<{ className?: string }>;
    badge?: number;
  }[] = [
    { id: 'overview', label: 'Overview', icon: LayoutDashboard },
    { id: 'labs', label: 'Partner Labs', icon: Building2, badge: pendingLabs || undefined },
    { id: 'users', label: 'Users & Roles', icon: Users },
    { id: 'catalog', label: 'Biomarker Catalog', icon: BookOpen, badge: unmatchedCount || undefined },
    { id: 'support', label: 'Support Desk', icon: HeadphonesIcon, badge: openTickets || undefined },
    { id: 'compliance', label: 'Compliance & Audits', icon: ShieldCheck },
    { id: 'operations', label: 'Health & Settings', icon: Activity },
  ];

  const handleNav = (id: AdminNavSection) => {
    onNavigate(id);
    setMobileMenuOpen(false);
  };

  const sidebarContent = (
    <div className="flex flex-col h-full">
      {/* Logo */}
      <div className="px-5 py-5 border-b border-[#E5E7EB] flex items-center gap-3">
        <div className="w-10 h-10 rounded-xl bg-gradient-to-br from-[#1B5E20] to-[#0E7A50] flex items-center justify-center text-white font-black text-lg shadow-sm">
          B
        </div>
        <div>
          <p className="text-base font-black text-[#111827] leading-tight tracking-tight">BioLens</p>
          <p className="text-[11px] font-bold text-[#1B5E20] uppercase tracking-wider">System Admin</p>
        </div>
      </div>

      {/* Navigation */}
      <nav className="flex-1 px-3 py-4 space-y-1 overflow-y-auto">
        {navItems.map((item) => {
          const Icon = item.icon;
          const active = activeSection === item.id;
          return (
            <button
              key={item.id}
              onClick={() => handleNav(item.id)}
              className={`w-full flex items-center justify-between px-3.5 py-2.5 rounded-xl text-sm font-semibold transition-all cursor-pointer ${
                active
                  ? 'bg-[#E8F5E9] text-[#1B5E20] shadow-xs'
                  : 'text-[#4B5563] hover:bg-[#F3F4F6] hover:text-[#111827]'
              }`}
            >
              <span className="flex items-center gap-3">
                <Icon className={`w-4 h-4 ${active ? 'text-[#1B5E20]' : 'text-[#6B7280]'}`} />
                {item.label}
              </span>
              {item.badge !== undefined && (
                <span
                  className={`px-2 py-0.5 rounded-full text-[11px] font-bold ${
                    active ? 'bg-[#1B5E20] text-white' : 'bg-[#FEF3C7] text-[#B45309]'
                  }`}
                >
                  {item.badge}
                </span>
              )}
            </button>
          );
        })}
      </nav>

      {/* Admin Footer */}
      <div className="p-4 border-t border-[#E5E7EB] bg-[#F9FAF8] space-y-3">
        <div className="flex items-center gap-2.5">
          <div className="w-9 h-9 rounded-full bg-[#1B5E20] text-white flex items-center justify-center text-xs font-extrabold shrink-0">
            {session?.admin.full_name
              .split(' ')
              .map((w) => w[0])
              .join('')
              .slice(0, 2)
              .toUpperCase() || 'SA'}
          </div>
          <div className="min-w-0">
            <p className="text-xs font-extrabold text-[#111827] truncate">{session?.admin.full_name}</p>
            <p className="text-[11px] text-[#6B7280] truncate">{session?.admin.email}</p>
          </div>
        </div>
        <div className="flex items-center gap-2">
          {apiMode === 'demo' && (
            <button
              onClick={resetDemoData}
              title="Restore initial sample dataset"
              className="flex-1 flex items-center justify-center gap-1.5 py-1.5 px-2.5 rounded-lg border border-[#D1D5DB] bg-white text-[11px] font-bold text-[#374151] hover:bg-[#F3F4F6] transition-colors cursor-pointer"
            >
              <RotateCcw className="w-3.5 h-3.5" />
              Reset Demo
            </button>
          )}
          <button
            onClick={signOut}
            className="flex-1 flex items-center justify-center gap-1.5 py-1.5 px-2.5 rounded-lg border border-[#FECACA] bg-[#FEF2F2] text-[11px] font-bold text-[#DC2626] hover:bg-[#FEE2E2] transition-colors cursor-pointer"
          >
            <LogOut className="w-3.5 h-3.5" />
            Sign Out
          </button>
        </div>
      </div>
    </div>
  );

  return (
    <div className="min-h-screen bg-[#F9FAFB] flex">
      {/* Desktop Sidebar */}
      <aside className="hidden lg:block w-64 bg-white border-r border-[#E5E7EB] shrink-0 sticky top-0 h-screen">
        {sidebarContent}
      </aside>

      {/* Mobile Drawer */}
      {mobileMenuOpen && (
        <div className="fixed inset-0 z-50 lg:hidden flex">
          <div className="fixed inset-0 bg-black/40" onClick={() => setMobileMenuOpen(false)} />
          <div className="relative z-10 w-64 bg-white h-full shadow-xl">{sidebarContent}</div>
        </div>
      )}

      {/* Main Content Area */}
      <div className="flex-1 min-w-0 flex flex-col">
        {/* Top Header */}
        <header className="sticky top-0 z-30 h-16 bg-white/95 backdrop-blur border-b border-[#E5E7EB] px-4 sm:px-6 flex items-center justify-between gap-4">
          <div className="flex items-center gap-3">
            <button
              onClick={() => setMobileMenuOpen(true)}
              className="lg:hidden p-2 rounded-xl border border-[#E5E7EB] text-[#4B5563] hover:bg-[#F3F4F6]"
              aria-label="Open menu"
            >
              <Menu className="w-5 h-5" />
            </button>
            <div className="flex items-center gap-2 text-xs font-semibold text-[#4B5563]">
              <span className="hidden sm:inline">Database:</span>
              <code className="font-mono text-[11px] bg-[#F3F4F6] px-2 py-0.5 rounded-md text-[#111827] font-bold">
                biolens (15 collections)
              </code>
            </div>
          </div>

          <div className="flex items-center gap-2.5">
            {config.maintenance_mode && (
              <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-bold bg-[#FEF3C7] text-[#B45309] border border-[#FDE68A]">
                <AlertTriangle className="w-3.5 h-3.5" />
                Maintenance Mode ON
              </span>
            )}
            <span
              className={`inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-bold border ${
                apiMode === 'live'
                  ? 'bg-[#DCFCE7] text-[#15803D] border-[#BBF7D0]'
                  : 'bg-[#E0F2FE] text-[#0369A1] border-[#BAE6FD]'
              }`}
            >
              <span
                className={`w-2 h-2 rounded-full ${apiMode === 'live' ? 'bg-[#16A34A]' : 'bg-[#0284C7]'}`}
              />
              {apiMode === 'live' ? 'Live FastAPI' : 'Interactive Demo Mode'}
            </span>
          </div>
        </header>

        {/* Page Container */}
        <main className="flex-1 p-4 sm:p-6 lg:p-8 max-w-[1440px] w-full mx-auto">{children}</main>
      </div>

      {/* Toast Stack */}
      <div className="fixed bottom-5 right-5 z-50 space-y-2.5 max-w-sm w-full pointer-events-none">
        {toasts.map((t) => (
          <div
            key={t.id}
            className={`pointer-events-auto p-4 rounded-2xl shadow-lg border flex items-start gap-3 bg-white animate-fade-in ${
              t.variant === 'error'
                ? 'border-[#FECACA]'
                : t.variant === 'info'
                  ? 'border-[#BAE6FD]'
                  : 'border-[#BBF7D0]'
            }`}
          >
            {t.variant === 'error' ? (
              <AlertTriangle className="w-5 h-5 text-[#DC2626] shrink-0 mt-0.5" />
            ) : t.variant === 'info' ? (
              <Info className="w-5 h-5 text-[#0284C7] shrink-0 mt-0.5" />
            ) : (
              <CheckCircle2 className="w-5 h-5 text-[#16A34A] shrink-0 mt-0.5" />
            )}
            <div className="flex-1 min-w-0">
              <p className="text-sm font-bold text-[#111827]">{t.title}</p>
              {t.description && <p className="text-xs text-[#4B5563] mt-0.5">{t.description}</p>}
            </div>
            <button
              onClick={() => dismissToast(t.id)}
              className="text-[#9CA3AF] hover:text-[#374151] cursor-pointer"
              aria-label="Dismiss toast"
            >
              <X className="w-4 h-4" />
            </button>
          </div>
        ))}
      </div>
    </div>
  );
}
