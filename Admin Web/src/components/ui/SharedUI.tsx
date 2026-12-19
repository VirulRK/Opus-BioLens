import React from 'react';
import { AlertTriangle, CheckCircle2, Info, ShieldAlert, X } from 'lucide-react';

export function Badge({
  children,
  variant = 'neutral',
}: {
  children: React.ReactNode;
  variant?: 'success' | 'warning' | 'danger' | 'info' | 'purple' | 'neutral' | 'mint';
}) {
  const styles: Record<string, string> = {
    success: 'bg-[#DCFCE7] text-[#15803D] border-[#BBF7D0]',
    mint: 'bg-[#E8F5E9] text-[#1B5E20] border-[#A7F3D0]',
    warning: 'bg-[#FEF3C7] text-[#B45309] border-[#FDE68A]',
    danger: 'bg-[#FEE2E2] text-[#DC2626] border-[#FECACA]',
    info: 'bg-[#E0F2FE] text-[#0369A1] border-[#BAE6FD]',
    purple: 'bg-[#F3E8FF] text-[#7C3AED] border-[#E9D5FF]',
    neutral: 'bg-[#F3F4F6] text-[#4B5563] border-[#E5E7EB]',
  };

  return (
    <span
      className={`inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold border whitespace-nowrap ${styles[variant]}`}
    >
      {children}
    </span>
  );
}

export function PageHeader({
  title,
  subtitle,
  action,
}: {
  title: string;
  subtitle: string;
  action?: React.ReactNode;
}) {
  return (
    <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4 mb-6">
      <div>
        <h1 className="text-2xl font-extrabold text-[#111827] tracking-tight">{title}</h1>
        <p className="text-sm text-[#4B5563] mt-0.5">{subtitle}</p>
      </div>
      {action && <div className="flex items-center gap-2.5 shrink-0">{action}</div>}
    </div>
  );
}

export function SlideOverDrawer({
  open,
  onClose,
  title,
  subtitle,
  children,
  footer,
}: {
  open: boolean;
  onClose: () => void;
  title: string;
  subtitle?: string;
  children: React.ReactNode;
  footer?: React.ReactNode;
}) {
  if (!open) return null;

  return (
    <div className="fixed inset-0 z-50 flex justify-end bg-black/35 backdrop-blur-[1px]">
      <div className="fixed inset-0" onClick={onClose} />
      <div className="relative z-10 w-full max-w-xl bg-white h-full shadow-2xl flex flex-col animate-slide-in border-l border-[#E5E7EB]">
        <div className="px-6 py-5 border-b border-[#E5E7EB] flex items-start justify-between gap-4 bg-[#F9FAF8]">
          <div>
            <h2 className="text-lg font-extrabold text-[#111827]">{title}</h2>
            {subtitle && <p className="text-xs text-[#6B7280] mt-0.5">{subtitle}</p>}
          </div>
          <button
            onClick={onClose}
            className="p-2 rounded-xl text-[#6B7280] hover:text-[#111827] hover:bg-[#E5E7EB]/60 transition-colors cursor-pointer"
            aria-label="Close drawer"
          >
            <X className="w-5 h-5" />
          </button>
        </div>
        <div className="flex-1 overflow-y-auto px-6 py-5">{children}</div>
        {footer && (
          <div className="px-6 py-4 border-t border-[#E5E7EB] bg-[#F9FAFB] flex items-center justify-end gap-3">
            {footer}
          </div>
        )}
      </div>
    </div>
  );
}

export function ConfirmAuditModal({
  open,
  onClose,
  onConfirm,
  title,
  description,
  confirmLabel,
  tone = 'danger',
  requireReason = true,
  reasonPlaceholder = 'Enter compliance reason (recorded permanently in audit_logs)...',
}: {
  open: boolean;
  onClose: () => void;
  onConfirm: (reason: string) => void;
  title: string;
  description: string;
  confirmLabel: string;
  tone?: 'danger' | 'warning' | 'primary';
  requireReason?: boolean;
  reasonPlaceholder?: string;
}) {
  const [reason, setReason] = React.useState('');

  React.useEffect(() => {
    if (open) setReason('');
  }, [open]);

  if (!open) return null;

  const canSubmit = !requireReason || reason.trim().length >= 5;

  const btnStyle =
    tone === 'danger'
      ? 'bg-[#DC2626] hover:bg-[#B91C1C] text-white'
      : tone === 'warning'
        ? 'bg-[#D97706] hover:bg-[#B45309] text-white'
        : 'bg-[#1B5E20] hover:bg-[#144517] text-white';

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/45 backdrop-blur-[1px]">
      <div className="bg-white rounded-2xl shadow-2xl max-w-md w-full border border-[#E5E7EB] overflow-hidden animate-fade-in">
        <div className="p-6">
          <div className="flex items-start gap-3.5">
            <div
              className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${
                tone === 'danger'
                  ? 'bg-[#FEE2E2] text-[#DC2626]'
                  : tone === 'warning'
                    ? 'bg-[#FEF3C7] text-[#D97706]'
                    : 'bg-[#E8F5E9] text-[#1B5E20]'
              }`}
            >
              {tone === 'danger' ? (
                <ShieldAlert className="w-5 h-5" />
              ) : tone === 'warning' ? (
                <AlertTriangle className="w-5 h-5" />
              ) : (
                <CheckCircle2 className="w-5 h-5" />
              )}
            </div>
            <div>
              <h3 className="text-base font-extrabold text-[#111827]">{title}</h3>
              <p className="text-sm text-[#4B5563] mt-1 leading-relaxed">{description}</p>
            </div>
          </div>

          <div className="mt-4">
            <label className="block text-xs font-bold text-[#374151] uppercase tracking-wide mb-1.5">
              Audit Reason {requireReason ? '(Required · min 5 chars)' : '(Optional)'}
            </label>
            <textarea
              value={reason}
              onChange={(e) => setReason(e.target.value)}
              rows={3}
              placeholder={reasonPlaceholder}
              className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] px-3.5 py-2.5 text-sm text-[#111827] focus:outline-none focus:ring-2 focus:ring-[#1B5E20]/25 focus:border-[#1B5E20]"
            />
            <p className="text-[11px] text-[#6B7280] mt-1 flex items-center gap-1">
              <Info className="w-3.5 h-3.5" />
              Automatically writes an immutable <code className="font-mono">ADMIN_ACTION</code> entry to{' '}
              <code className="font-mono">audit_logs</code>.
            </p>
          </div>
        </div>

        <div className="px-6 py-4 bg-[#F9FAFB] border-t border-[#E5E7EB] flex items-center justify-end gap-2.5">
          <button
            onClick={onClose}
            className="px-4 py-2 rounded-xl text-sm font-semibold text-[#4B5563] hover:bg-[#E5E7EB]/60 transition-colors cursor-pointer"
          >
            Cancel
          </button>
          <button
            disabled={!canSubmit}
            onClick={() => {
              onConfirm(reason.trim());
              onClose();
            }}
            className={`px-4 py-2 rounded-xl text-sm font-bold transition-colors cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed ${btnStyle}`}
          >
            {confirmLabel}
          </button>
        </div>
      </div>
    </div>
  );
}

export function formatRelativeDate(iso: string | null | undefined): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  return d.toLocaleString('en-LK', {
    month: 'short',
    day: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}
