import React, { useEffect, useRef, useState } from 'react';
import {
  Camera,
  FileText,
  FolderOpen,
  Image as ImageIcon,
  Lightbulb,
  Lock,
  Plus,
  Send,
  Sparkles,
  X,
} from 'lucide-react';
import { SelectReportsModal } from '../components/common/SelectReportsModal';
import { useBioLens } from '../context/BioLensContext';
import type { LabReportModel } from '../types/biolens';

interface MediaAttachment {
  type: 'image' | 'file' | 'camera';
  name: string;
}

const STARTERS = [
  { label: 'Explain abnormal results', prompt: 'Explain my latest abnormal results in simple terms.' },
  { label: 'Diet suggestions', prompt: 'What Sri Lankan meals can help lower my glucose?' },
  { label: 'Questions for doctor', prompt: 'What questions should I ask my doctor about my HbA1c?' },
];

export const AiChatPage: React.FC = () => {
  const { state, isViewOnlyMode, sendChatMessage } = useBioLens();
  const [draft, setDraft] = useState('');
  const [menuOpen, setMenuOpen] = useState(false);
  const [attachedReports, setAttachedReports] = useState<LabReportModel[]>([]);
  const [attachedMedia, setAttachedMedia] = useState<MediaAttachment[]>([]);
  const [showSelectReportModal, setShowSelectReportModal] = useState(false);

  const threadRef = useRef<HTMLDivElement | null>(null);
  const fileInputRef = useRef<HTMLInputElement | null>(null);

  useEffect(() => {
    if (threadRef.current) {
      threadRef.current.scrollTop = threadRef.current.scrollHeight;
    }
  }, [state.chatMessages.length]);

  const submitMessage = (overrideText?: string) => {
    const raw = (overrideText !== undefined ? overrideText : draft).trim();
    if (!raw && attachedReports.length === 0 && attachedMedia.length === 0) return;

    let promptText = raw;
    const repNames = attachedReports.map((r) => r.title);
    if (repNames.length > 0) {
      promptText = promptText
        ? `${promptText} [Attached Reports: ${repNames.join(', ')}]`
        : `Please analyze the attached report(s): ${repNames.join(', ')}`;
    }
    if (attachedMedia.length > 0) {
      promptText = `${promptText} [Attachments: ${attachedMedia.map((m) => m.name).join(', ')}]`.trim();
    }

    sendChatMessage(promptText, repNames);
    setDraft('');
    setAttachedReports([]);
    setAttachedMedia([]);
    setMenuOpen(false);
  };

  return (
    <div className="page-container" style={{ paddingBottom: 24 }}>
      <div className="page-title-block" style={{ marginBottom: 14 }}>
        <div className="page-title-row">
          <div>
            <h1 className="page-title">AI Health Assistant</h1>
            <p className="page-subtitle">
              Contextual, PII-anonymized guidance grounded in your longitudinal lab records.
            </p>
          </div>
          {state.chatContextReport && (
            <span className="pill pill-mint" style={{ padding: '7px 12px' }}>
              <FileText size={14} /> Context: {state.chatContextReport}
            </span>
          )}
        </div>
      </div>

      <div className="chip-row" style={{ marginBottom: 14 }}>
        {STARTERS.map((s) => (
          <button
            key={s.label}
            type="button"
            className="chip"
            disabled={isViewOnlyMode}
            style={isViewOnlyMode ? { opacity: 0.55, cursor: 'not-allowed' } : undefined}
            onClick={() => submitMessage(s.prompt)}
          >
            <Sparkles size={14} /> {s.label}
          </button>
        ))}
      </div>

      <div className="chat-shell">
        <div className="chat-thread" ref={threadRef}>
          {state.chatMessages.map((msg, idx) =>
            msg.isUser ? (
              <div key={idx} className="chat-msg-user">
                {msg.text}
              </div>
            ) : (
              <div key={idx} className="chat-msg-ai-row">
                <div className="chat-ai-avatar">
                  <Sparkles size={18} />
                </div>
                <div className="chat-msg-ai-bubble">
                  <div style={{ fontWeight: 700 }}>{msg.text}</div>
                  {msg.comparisonBullets && msg.comparisonBullets.length > 0 && (
                    <ul
                      style={{
                        margin: '10px 0 0',
                        paddingLeft: 18,
                        display: 'flex',
                        flexDirection: 'column',
                        gap: 6,
                      }}
                    >
                      {msg.comparisonBullets.map((b, bi) => (
                        <li key={bi}>{b}</li>
                      ))}
                    </ul>
                  )}
                  {msg.mealTip && (
                    <div className="chat-meal-box">
                      <div
                        style={{
                          display: 'flex',
                          alignItems: 'center',
                          gap: 6,
                          fontWeight: 800,
                          marginBottom: 4,
                        }}
                      >
                        <Lightbulb size={15} /> Meal &amp; Lifestyle Tip
                      </div>
                      <div>{msg.mealTip}</div>
                    </div>
                  )}
                </div>
              </div>
            )
          )}
        </div>

        {isViewOnlyMode ? (
          <div
            style={{
              padding: '16px 20px',
              background: 'var(--bl-attention-light)',
              borderTop: '1px solid rgba(217,119,6,0.3)',
              display: 'flex',
              alignItems: 'center',
              gap: 12,
            }}
          >
            <span style={{ color: 'var(--bl-attention)', display: 'flex' }}>
              <Lock size={20} />
            </span>
            <span style={{ fontSize: 13.5, fontWeight: 700, color: 'var(--bl-attention)' }}>
              AI Chat is restricted in View-Only mode. Switch to your account or request Privileged Access.
            </span>
          </div>
        ) : (
          <div className="chat-composer">
            {menuOpen && (
              <div className="chat-attach-menu">
                <button
                  type="button"
                  className="chat-attach-item"
                  onClick={() => {
                    setMenuOpen(false);
                    setShowSelectReportModal(true);
                  }}
                >
                  <span className="attach-ic">
                    <FileText size={17} />
                  </span>
                  <span>Select Report</span>
                </button>
                <button
                  type="button"
                  className="chat-attach-item"
                  onClick={() => {
                    setMenuOpen(false);
                    setAttachedMedia((m) => [
                      ...m,
                      { type: 'image', name: `Blood_Report_Scan_${m.length + 1}.png` },
                    ]);
                  }}
                >
                  <span className="attach-ic">
                    <ImageIcon size={17} />
                  </span>
                  <span>Image</span>
                </button>
                <button
                  type="button"
                  className="chat-attach-item"
                  onClick={() => {
                    setMenuOpen(false);
                    fileInputRef.current?.click();
                  }}
                >
                  <span className="attach-ic">
                    <FolderOpen size={17} />
                  </span>
                  <span>File</span>
                </button>
                <button
                  type="button"
                  className="chat-attach-item"
                  onClick={() => {
                    setMenuOpen(false);
                    setAttachedMedia((m) => [
                      ...m,
                      { type: 'camera', name: `Photo_Capture_${m.length + 1}.jpg` },
                    ]);
                  }}
                >
                  <span className="attach-ic">
                    <Camera size={17} />
                  </span>
                  <span>Camera</span>
                </button>
              </div>
            )}

            {(attachedReports.length > 0 || attachedMedia.length > 0) && (
              <div className="chip-row" style={{ marginBottom: 10 }}>
                {attachedReports.map((r) => (
                  <span key={r.id} className="pill pill-mint" style={{ padding: '5px 10px' }}>
                    <FileText size={13} /> {r.title}
                    <button
                      type="button"
                      style={{ display: 'flex', marginLeft: 3 }}
                      onClick={() => setAttachedReports((prev) => prev.filter((x) => x.id !== r.id))}
                    >
                      <X size={13} />
                    </button>
                  </span>
                ))}
                {attachedMedia.map((m, idx) => (
                  <span key={`${m.name}-${idx}`} className="pill pill-neutral" style={{ padding: '5px 10px' }}>
                    {m.type === 'image' ? (
                      <ImageIcon size={13} />
                    ) : m.type === 'camera' ? (
                      <Camera size={13} />
                    ) : (
                      <FileText size={13} />
                    )}{' '}
                    {m.name}
                    <button
                      type="button"
                      style={{ display: 'flex', marginLeft: 3 }}
                      onClick={() => setAttachedMedia((prev) => prev.filter((_, i) => i !== idx))}
                    >
                      <X size={13} />
                    </button>
                  </span>
                ))}
              </div>
            )}

            <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
              <button
                type="button"
                className="icon-btn"
                aria-label="Attach context"
                style={{
                  width: 46,
                  height: 46,
                  borderRadius: 16,
                  background: menuOpen ? 'var(--bl-forest)' : 'var(--bl-bg)',
                  color: menuOpen ? '#fff' : 'var(--bl-forest)',
                  borderColor: menuOpen ? 'var(--bl-forest)' : 'var(--bl-border)',
                }}
                onClick={() => setMenuOpen((o) => !o)}
              >
                {menuOpen ? <X size={20} /> : <Plus size={22} />}
              </button>
              <input
                type="text"
                className="bl-input"
                style={{ flex: 1 }}
                placeholder="Ask AI about reports, diet, or biomarkers..."
                value={draft}
                onChange={(e) => setDraft(e.target.value)}
                onKeyDown={(e) => {
                  if (e.key === 'Enter' && !e.shiftKey) {
                    e.preventDefault();
                    submitMessage();
                  }
                }}
              />
              <button
                type="button"
                className="btn btn-primary"
                style={{ width: 46, height: 46, padding: 0, borderRadius: 16 }}
                aria-label="Send message"
                onClick={() => submitMessage()}
              >
                <Send size={19} />
              </button>
            </div>

            <input
              ref={fileInputRef}
              type="file"
              accept=".pdf,image/*"
              style={{ display: 'none' }}
              onChange={(e) => {
                const file = e.target.files?.[0];
                if (file) {
                  setAttachedMedia((m) => [...m, { type: 'file', name: file.name }]);
                }
                e.target.value = '';
              }}
            />
          </div>
        )}
      </div>

      {showSelectReportModal && (
        <SelectReportsModal
          title="Attach Reports to AI Chat"
          initialIds={attachedReports.map((r) => r.id)}
          onClose={() => setShowSelectReportModal(false)}
          onConfirm={(chosen) => {
            setAttachedReports(chosen);
            setShowSelectReportModal(false);
          }}
        />
      )}
    </div>
  );
};
