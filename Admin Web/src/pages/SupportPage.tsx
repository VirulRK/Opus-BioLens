import { useMemo, useState } from 'react';
import { CheckCircle2, Clock, HeadphonesIcon, Search, Send, Sparkles, Star } from 'lucide-react';
import { useAdmin } from '../context/AdminContext';
import { CANNED_SUPPORT_REPLIES } from '../data/seedData';
import { Badge, PageHeader, formatRelativeDate } from '../components/ui/SharedUI';

export function SupportPage() {
  const { tickets, replyAndResolveTicket } = useAdmin();
  const [filter, setFilter] = useState<'all' | 'open' | 'resolved'>('all');
  const [search, setSearch] = useState('');
  const [selectedId, setSelectedId] = useState<string | null>(tickets[0]?._id ?? null);
  const [replyDraft, setReplyDraft] = useState('');

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return tickets
      .filter((t) => {
        if (filter === 'open' && t.is_resolved) return false;
        if (filter === 'resolved' && !t.is_resolved) return false;
        if (!q) return true;
        return (
          t.ticket_code.toLowerCase().includes(q) ||
          t.subject.toLowerCase().includes(q) ||
          t.username.toLowerCase().includes(q)
        );
      })
      .sort((a, b) => Number(a.is_resolved) - Number(b.is_resolved));
  }, [tickets, filter, search]);

  const selected = tickets.find((t) => t._id === selectedId) ?? filtered[0] ?? null;

  const rated = tickets.filter((t) => t.user_rating !== null);
  const avgCsat =
    rated.length > 0
      ? (rated.reduce((sum, t) => sum + (t.user_rating ?? 0), 0) / rated.length).toFixed(1)
      : '—';

  const selectTicket = (id: string) => {
    setSelectedId(id);
    const t = tickets.find((x) => x._id === id);
    setReplyDraft(t?.admin_reply ?? '');
  };

  const handleSend = (markResolved: boolean) => {
    if (!selected || !replyDraft.trim()) return;
    replyAndResolveTicket(selected._id, replyDraft.trim(), markResolved);
  };

  return (
    <div>
      <PageHeader
        title="Customer Support Desk"
        subtitle="Respond to user tickets submitted via Mobile App & User Web Support Modal. Resolving dispatches an in-app notification automatically."
        action={
          <div className="flex items-center gap-2 bg-white border border-[#E5E7EB] rounded-xl px-3.5 py-2">
            <Star className="w-4 h-4 fill-amber-400 text-amber-400" />
            <span className="text-xs font-extrabold text-[#111827]">CSAT {avgCsat} / 5.0</span>
            <span className="text-xs text-[#6B7280]">({rated.length} ratings)</span>
          </div>
        }
      />

      {/* Split-Pane Inbox */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        {/* Left List */}
        <div className="lg:col-span-5 bg-white rounded-2xl border border-[#E5E7EB] flex flex-col overflow-hidden">
          <div className="p-4 border-b border-[#E5E7EB] space-y-3">
            <div className="flex items-center gap-2">
              {(['all', 'open', 'resolved'] as const).map((tab) => {
                const count =
                  tab === 'all'
                    ? tickets.length
                    : tab === 'open'
                      ? tickets.filter((t) => !t.is_resolved).length
                      : tickets.filter((t) => t.is_resolved).length;
                return (
                  <button
                    key={tab}
                    onClick={() => setFilter(tab)}
                    className={`flex-1 py-1.5 rounded-xl text-xs font-bold capitalize cursor-pointer ${
                      filter === tab
                        ? 'bg-[#1B5E20] text-white'
                        : 'bg-[#F3F4F6] text-[#4B5563] hover:bg-[#E5E7EB]'
                    }`}
                  >
                    {tab === 'open' ? 'In Review' : tab} ({count})
                  </button>
                );
              })}
            </div>
            <div className="relative">
              <Search className="w-4 h-4 text-[#9CA3AF] absolute left-3.5 top-1/2 -translate-y-1/2" />
              <input
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="Search ticket code, subject, @username..."
                className="w-full pl-10 pr-3.5 py-2 rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] text-sm"
              />
            </div>
          </div>

          <div className="divide-y divide-[#F3F4F6] max-h-[600px] overflow-y-auto">
            {filtered.map((t) => {
              const active = selected?._id === t._id;
              return (
                <button
                  key={t._id}
                  onClick={() => selectTicket(t._id)}
                  className={`w-full text-left p-4 transition-colors cursor-pointer ${
                    active ? 'bg-[#F3FAF5] border-l-4 border-[#1B5E20]' : 'hover:bg-[#F9FAFB]'
                  }`}
                >
                  <div className="flex items-center justify-between gap-2">
                    <span className="font-mono text-xs font-extrabold text-[#1B5E20]">{t.ticket_code}</span>
                    <Badge variant={t.is_resolved ? 'success' : 'warning'}>
                      {t.is_resolved ? 'Resolved' : 'In Review'}
                    </Badge>
                  </div>
                  <p className="text-sm font-bold text-[#111827] mt-1.5 line-clamp-1">{t.subject}</p>
                  <p className="text-xs text-[#6B7280] mt-1 line-clamp-2">{t.query}</p>
                  <div className="flex items-center justify-between mt-2.5 text-[11px] text-[#6B7280]">
                    <span>@{t.username} · {t.category}</span>
                    <span>{formatRelativeDate(t.created_at)}</span>
                  </div>
                </button>
              );
            })}
            {filtered.length === 0 && (
              <div className="p-10 text-center text-sm text-[#6B7280]">No tickets found.</div>
            )}
          </div>
        </div>

        {/* Right Detail & Reply Pane */}
        <div className="lg:col-span-7 bg-white rounded-2xl border border-[#E5E7EB] p-6 flex flex-col justify-between">
          {selected ? (
            <div className="space-y-5">
              <div className="flex items-start justify-between gap-4 border-b border-[#E5E7EB] pb-4">
                <div>
                  <div className="flex items-center gap-2 flex-wrap">
                    <span className="font-mono text-xs font-extrabold px-2 py-0.5 rounded bg-[#E8F5E9] text-[#1B5E20]">
                      {selected.ticket_code}
                    </span>
                    <Badge variant="neutral">{selected.category}</Badge>
                    <Badge variant={selected.is_resolved ? 'success' : 'warning'}>
                      {selected.is_resolved ? 'Resolved' : 'In Review'}
                    </Badge>
                  </div>
                  <h3 className="text-lg font-extrabold text-[#111827] mt-2">{selected.subject}</h3>
                  <p className="text-xs text-[#6B7280] mt-1">
                    Submitted by <span className="font-bold text-[#374151]">@{selected.username}</span> (
                    <code className="font-mono">{selected.user_id}</code>) · {formatRelativeDate(selected.created_at)}
                  </p>
                </div>
              </div>

              {/* User Query Bubble */}
              <div className="p-4 rounded-2xl bg-[#F9FAFB] border border-[#E5E7EB]">
                <p className="text-[11px] font-extrabold uppercase tracking-wider text-[#6B7280] mb-1.5">
                  Patient Inquiry
                </p>
                <p className="text-sm text-[#111827] leading-relaxed">{selected.query}</p>
              </div>

              {/* Existing Admin Reply & Rating */}
              {selected.admin_reply && (
                <div className="p-4 rounded-2xl bg-[#E8F5E9]/70 border border-[#BBF7D0]">
                  <div className="flex items-center justify-between text-[11px] font-bold text-[#166534] mb-1.5">
                    <span>Current Admin Reply ({selected.responded_by_admin_id})</span>
                    <span>{formatRelativeDate(selected.responded_at)}</span>
                  </div>
                  <p className="text-sm text-[#14532D] leading-relaxed">{selected.admin_reply}</p>
                  {selected.user_rating !== null && (
                    <div className="mt-3 pt-2.5 border-t border-[#BBF7D0] flex items-center gap-1.5 text-xs font-bold text-[#B45309]">
                      <Star className="w-4 h-4 fill-amber-400 text-amber-400" />
                      User rated this response {selected.user_rating} / 5 stars
                    </div>
                  )}
                </div>
              )}

              {/* Canned Replies */}
              <div>
                <div className="flex items-center gap-1.5 text-xs font-bold text-[#4B5563] mb-2">
                  <Sparkles className="w-3.5 h-3.5 text-[#1B5E20]" />
                  Quick Canned Reply Templates
                </div>
                <div className="flex flex-wrap gap-2">
                  {CANNED_SUPPORT_REPLIES.map((tpl) => (
                    <button
                      key={tpl.label}
                      type="button"
                      onClick={() => setReplyDraft(tpl.body)}
                      className="px-3 py-1.5 rounded-xl bg-[#F3F4F6] hover:bg-[#E8F5E9] hover:text-[#1B5E20] text-xs font-semibold text-[#374151] transition-colors cursor-pointer"
                    >
                      {tpl.label}
                    </button>
                  ))}
                </div>
              </div>

              {/* Reply Textarea */}
              <div>
                <label className="block text-xs font-bold uppercase tracking-wider text-[#374151] mb-1.5">
                  Admin Reply (shown inside Mobile &amp; User Web Support Modal)
                </label>
                <textarea
                  rows={4}
                  value={replyDraft}
                  onChange={(e) => setReplyDraft(e.target.value)}
                  placeholder="Write a clear, helpful reply to the user..."
                  className="w-full rounded-xl border border-[#D1D5DB] bg-[#F9FAFB] p-3.5 text-sm text-[#111827] focus:outline-none focus:ring-2 focus:ring-[#1B5E20]/25 focus:border-[#1B5E20]"
                />
              </div>

              <div className="flex items-center justify-end gap-2.5">
                <button
                  disabled={!replyDraft.trim()}
                  onClick={() => handleSend(false)}
                  className="px-4 py-2.5 rounded-xl border border-[#D1D5DB] bg-white hover:bg-[#F3F4F6] text-xs font-bold text-[#374151] inline-flex items-center gap-1.5 cursor-pointer disabled:opacity-40"
                >
                  <Clock className="w-4 h-4" />
                  Save Reply (Keep In Review)
                </button>
                <button
                  disabled={!replyDraft.trim()}
                  onClick={() => handleSend(true)}
                  className="px-5 py-2.5 rounded-xl bg-[#1B5E20] hover:bg-[#144517] text-white text-xs font-bold inline-flex items-center gap-1.5 shadow-xs cursor-pointer disabled:opacity-40"
                >
                  <CheckCircle2 className="w-4 h-4" />
                  <Send className="w-3.5 h-3.5" />
                  Send Reply &amp; Mark Resolved
                </button>
              </div>
            </div>
          ) : (
            <div className="py-16 text-center text-[#6B7280]">
              <HeadphonesIcon className="w-10 h-10 mx-auto text-[#9CA3AF] mb-2" />
              Select a support ticket from the inbox to respond.
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
