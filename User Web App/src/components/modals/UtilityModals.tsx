import React, { useState } from 'react';
import {
  Bell,
  CheckCheck,
  Edit3,
  FileCheck2,
  FileText,
  Headphones,
  Lock,
  LogOut,
  QrCode,
  RotateCcw,
  Send,
  Settings,
  Shield,
  Sparkles,
  Star,
  Trash2,
  User,
  Users,
} from 'lucide-react';
import { Modal } from '../common/Modal';
import { Avatar, renderPresetIcon } from '../common/Avatar';
import { AVATAR_PRESETS } from '../../data/mockData';
import { useBioLens } from '../../context/BioLensContext';
import type { NotificationItemModel } from '../../types/biolens';

/* ==================== 1. NOTIFICATIONS MODAL ==================== */

export const NotificationsModal: React.FC<{ onClose: () => void }> = ({ onClose }) => {
  const {
    state,
    markAllNotificationsAsRead,
    markNotificationAsRead,
    removeNotification,
    setTab,
    setActiveModal,
    showToast,
  } = useBioLens();

  const unread = state.notifications.filter((n) => !n.isRead).length;

  const getNotifMeta = (iconType: NotificationItemModel['iconType']) => {
    switch (iconType) {
      case 'labReport':
        return { bg: 'var(--bl-danger-light)', fg: 'var(--bl-danger)', icon: <FileText size={18} /> };
      case 'aiAnalysis':
        return { bg: 'var(--bl-mint-light)', fg: 'var(--bl-forest)', icon: <Sparkles size={18} /> };
      case 'familyRequest':
      case 'caregiverRequest':
        return { bg: 'var(--bl-warning-light)', fg: '#B45309', icon: <Users size={18} /> };
      case 'doctorQr':
        return { bg: 'var(--bl-success-light)', fg: 'var(--bl-success)', icon: <QrCode size={18} /> };
      case 'inviteSent':
      default:
        return { bg: 'var(--bl-mint-light)', fg: 'var(--bl-forest)', icon: <Send size={18} /> };
    }
  };

  const handleOpenNotification = (notif: NotificationItemModel) => {
    markNotificationAsRead(notif.id);
    if (notif.iconType === 'labReport') {
      onClose();
      setTab('reports');
    } else if (notif.iconType === 'aiAnalysis') {
      onClose();
      setTab('chat');
    } else if (notif.iconType === 'doctorQr') {
      onClose();
      setTab('doctorShare');
    } else if (
      notif.iconType === 'familyRequest' ||
      notif.iconType === 'caregiverRequest' ||
      notif.iconType === 'inviteSent'
    ) {
      onClose();
      setTab('family');
      setActiveModal({ type: 'requestCenter' });
    }
  };

  const handleDismiss = () => {
    if (unread > 0) {
      markAllNotificationsAsRead();
    }
    onClose();
  };

  return (
    <Modal title="Notifications" icon={<Bell size={22} />} onClose={handleDismiss}>
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 12,
          marginBottom: 16,
          flexWrap: 'wrap',
        }}
      >
        <span style={{ fontSize: 13, color: 'var(--bl-text-secondary)', fontWeight: 600 }}>
          {unread > 0 ? `${unread} unread notification${unread > 1 ? 's' : ''}` : 'All caught up'}
        </span>
        {unread > 0 && (
          <button
            type="button"
            className="btn btn-secondary btn-sm"
            onClick={() => {
              markAllNotificationsAsRead();
              showToast('Notifications', 'All alerts marked as read.', 'info');
            }}
          >
            <CheckCheck size={14} /> Mark all read
          </button>
        )}
      </div>

      {state.notifications.length === 0 ? (
        <div className="empty-state">
          <div className="empty-state-icon">
            <Bell size={26} />
          </div>
          <h4>No notifications</h4>
          <p>Lab alerts, family access updates, and Doctor Share events appear here.</p>
        </div>
      ) : (
        <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
          {state.notifications.map((n) => {
            const meta = getNotifMeta(n.iconType);
            return (
              <div
                key={n.id}
                className="bl-card"
                onClick={() => handleOpenNotification(n)}
                style={{
                  padding: '14px 16px',
                  cursor: 'pointer',
                  background: n.isRead ? 'var(--bl-surface)' : 'var(--bl-surface-soft)',
                  borderColor: n.isRead ? 'var(--bl-border)' : 'var(--bl-mint)',
                  display: 'flex',
                  alignItems: 'flex-start',
                  gap: 12,
                }}
              >
                <div
                  style={{
                    width: 38,
                    height: 38,
                    borderRadius: 12,
                    background: meta.bg,
                    color: meta.fg,
                    display: 'grid',
                    placeItems: 'center',
                    flexShrink: 0,
                  }}
                >
                  {meta.icon}
                </div>
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 4 }}>
                    <span style={{ fontSize: 14, fontWeight: n.isRead ? 700 : 900 }}>{n.title}</span>
                    {!n.isRead && (
                      <span
                        style={{
                          width: 8,
                          height: 8,
                          borderRadius: '50%',
                          background: 'var(--bl-forest)',
                          flexShrink: 0,
                        }}
                      />
                    )}
                  </div>
                  <p style={{ margin: '0 0 6px', fontSize: 13, color: 'var(--bl-text-secondary)', lineHeight: 1.45 }}>
                    {n.subtitle}
                  </p>
                  <span style={{ fontSize: 11.5, color: 'var(--bl-text-muted)', fontWeight: 600 }}>{n.time}</span>
                </div>
                <button
                  type="button"
                  className="icon-btn"
                  style={{ width: 30, height: 30 }}
                  title="Dismiss"
                  onClick={(e) => {
                    e.stopPropagation();
                    removeNotification(n.id);
                  }}
                >
                  <Trash2 size={14} />
                </button>
              </div>
            );
          })}
        </div>
      )}
    </Modal>
  );
};

/* ==================== 2. SUPPORT MODAL ==================== */

export const SupportModal: React.FC<{ onClose: () => void }> = ({ onClose }) => {
  const { state, submitSupportTicket, rateSupportTicket, showToast } = useBioLens();
  const [subject, setSubject] = useState('');
  const [query, setQuery] = useState('');

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!subject.trim() || !query.trim()) {
      showToast('Missing Details', 'Please fill in both subject and description.', 'warning');
      return;
    }
    submitSupportTicket(subject, query);
    setSubject('');
    setQuery('');
    showToast('Ticket Submitted', 'Support ticket queued for review.', 'forest');
  };

  return (
    <Modal title="Help & Support" icon={<Headphones size={22} />} wide onClose={onClose}>
      <p style={{ margin: '0 0 18px', fontSize: 13.5, color: 'var(--bl-text-secondary)' }}>
        Need help with OCR parsing, biomarker trends, or caregiver permissions? Send our clinical support desk a note.
      </p>

      <form
        onSubmit={handleSubmit}
        className="bl-card"
        style={{ background: 'var(--bl-surface-soft)', marginBottom: 20 }}
      >
        <div style={{ fontSize: 14.5, fontWeight: 900, marginBottom: 12 }}>Submit a Support Query</div>
        <div className="form-group">
          <label className="form-label" htmlFor="supSubject">
            Subject
          </label>
          <input
            id="supSubject"
            className="form-input"
            value={subject}
            onChange={(e) => setSubject(e.target.value)}
            placeholder="e.g., OCR value mismatch on lipid panel"
          />
        </div>
        <div className="form-group" style={{ marginBottom: 14 }}>
          <label className="form-label" htmlFor="supQuery">
            Description
          </label>
          <textarea
            id="supQuery"
            className="form-input"
            rows={3}
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Describe your issue or question..."
          />
        </div>
        <button type="submit" className="btn btn-primary btn-sm">
          <Send size={14} /> Submit Ticket
        </button>
      </form>

      <div style={{ fontSize: 14.5, fontWeight: 900, marginBottom: 10 }}>
        Your Support Tickets ({state.supportTickets.length})
      </div>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
        {state.supportTickets.map((t) => (
          <div key={t.id} className="bl-card" style={{ padding: '14px 16px' }}>
            <div
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                gap: 8,
                marginBottom: 6,
                flexWrap: 'wrap',
              }}
            >
              <div style={{ fontSize: 14, fontWeight: 800 }}>
                {t.id} — {t.subject}
              </div>
              <span className={`pill ${t.isResolved ? 'pill-success' : 'pill-warning'}`}>
                {t.isResolved ? 'Resolved' : 'In Review'}
              </span>
            </div>
            <p style={{ margin: '0 0 8px', fontSize: 13, color: 'var(--bl-text-secondary)' }}>{t.query}</p>
            {t.adminReply && (
              <div
                style={{
                  background: 'var(--bl-mint-light)',
                  borderRadius: 10,
                  padding: '10px 12px',
                  fontSize: 12.5,
                  color: 'var(--bl-text-primary)',
                  marginBottom: 8,
                }}
              >
                <strong style={{ color: 'var(--bl-forest)' }}>BioLens Desk:</strong> {t.adminReply}
              </div>
            )}
            <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
              <span style={{ fontSize: 12, color: 'var(--bl-text-muted)', fontWeight: 600 }}>Rate support:</span>
              {[1, 2, 3, 4, 5].map((star) => {
                const active = (t.userRating || 0) >= star;
                return (
                  <button
                    key={star}
                    type="button"
                    aria-label={`Rate ${star} stars`}
                    onClick={() => {
                      rateSupportTicket(t.id, star);
                      showToast('Feedback Recorded', `Rated ${t.id} ${star}/5 stars.`, 'forest');
                    }}
                    style={{
                      border: 'none',
                      background: 'transparent',
                      padding: 2,
                      cursor: 'pointer',
                      color: active ? '#F59E0B' : 'var(--bl-border-strong)',
                    }}
                  >
                    <Star size={16} fill={active ? '#F59E0B' : 'none'} />
                  </button>
                );
              })}
            </div>
          </div>
        ))}
      </div>
    </Modal>
  );
};

/* ==================== 3. PROFILE MODAL ==================== */

export const ProfileModal: React.FC<{ editMode: boolean; onClose: () => void }> = ({ editMode, onClose }) => {
  const { currentUser, updateProfileData, updateProfileImage, showToast } = useBioLens();
  const [isEditing, setIsEditing] = useState(editMode);
  const [fullName, setFullName] = useState(currentUser.fullName);
  const [email, setEmail] = useState(currentUser.email);
  const [age, setAge] = useState(currentUser.age);
  const [gender, setGender] = useState(currentUser.gender);
  const [weight, setWeight] = useState(currentUser.weight);

  const handleSave = (e: React.FormEvent) => {
    e.preventDefault();
    if (!fullName.trim() || !email.trim()) {
      showToast('Validation', 'Name and email are required.', 'warning');
      return;
    }
    updateProfileData({ fullName, email, age, gender, weight });
    setIsEditing(false);
    showToast('Profile Updated', 'Personal health demographics saved.', 'forest');
  };

  return (
    <Modal title="User Profile" icon={<User size={22} />} onClose={onClose}>
      <div
        className="bl-card"
        style={{
          background: 'linear-gradient(135deg, var(--bl-surface-soft), var(--bl-mint-light))',
          display: 'flex',
          alignItems: 'center',
          gap: 16,
          marginBottom: 18,
        }}
      >
        <Avatar fullName={currentUser.fullName} profileImage={currentUser.profileImage} size={64} showBadge />
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ fontSize: 18, fontWeight: 900 }}>{currentUser.fullName}</div>
          <div style={{ fontSize: 13, color: 'var(--bl-forest)', fontWeight: 700 }}>@{currentUser.username}</div>
          <div style={{ fontSize: 12.5, color: 'var(--bl-text-secondary)', marginTop: 2 }}>{currentUser.email}</div>
        </div>
        {!isEditing && (
          <button type="button" className="btn btn-secondary btn-sm" onClick={() => setIsEditing(true)}>
            <Edit3 size={14} /> Edit
          </button>
        )}
      </div>

      {isEditing && (
        <div style={{ marginBottom: 18 }}>
          <div style={{ fontSize: 12.5, fontWeight: 800, color: 'var(--bl-text-secondary)', marginBottom: 8 }}>
            Choose Wellness Avatar
          </div>
          <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
            <button
              type="button"
              className={`pill ${!currentUser.profileImage ? 'pill-forest' : 'pill-mint'}`}
              style={{ border: 'none', cursor: 'pointer', padding: '8px 12px' }}
              onClick={() => updateProfileImage(null)}
            >
              Initials
            </button>
            {AVATAR_PRESETS.map((preset) => {
              const selected = currentUser.profileImage === preset.key;
              return (
                <button
                  key={preset.key}
                  type="button"
                  onClick={() => updateProfileImage(preset.key)}
                  style={{
                    display: 'inline-flex',
                    alignItems: 'center',
                    gap: 6,
                    padding: '6px 12px',
                    borderRadius: 999,
                    border: selected ? `2px solid ${preset.color}` : '1.5px solid var(--bl-border)',
                    background: selected ? 'var(--bl-surface)' : 'var(--bl-surface-soft)',
                    color: preset.color,
                    fontSize: 12.5,
                    fontWeight: 700,
                    cursor: 'pointer',
                  }}
                >
                  {renderPresetIcon(preset.icon, 14)}
                  <span style={{ color: 'var(--bl-text-primary)' }}>{preset.label}</span>
                </button>
              );
            })}
          </div>
        </div>
      )}

      {isEditing ? (
        <form onSubmit={handleSave}>
          <div className="form-group">
            <label className="form-label" htmlFor="profName">
              Full Name
            </label>
            <input
              id="profName"
              className="form-input"
              value={fullName}
              onChange={(e) => setFullName(e.target.value)}
            />
          </div>
          <div className="form-group">
            <label className="form-label" htmlFor="profEmail">
              Email Address
            </label>
            <input
              id="profEmail"
              type="email"
              className="form-input"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
            />
          </div>
          <div className="form-row-2">
            <div className="form-group">
              <label className="form-label" htmlFor="profAge">
                Age (yrs)
              </label>
              <input
                id="profAge"
                className="form-input"
                value={age}
                onChange={(e) => setAge(e.target.value)}
              />
            </div>
            <div className="form-group">
              <label className="form-label" htmlFor="profWeight">
                Weight (kg)
              </label>
              <input
                id="profWeight"
                className="form-input"
                value={weight}
                onChange={(e) => setWeight(e.target.value)}
              />
            </div>
          </div>
          <div className="form-group">
            <label className="form-label" htmlFor="profGender">
              Biological Sex
            </label>
            <select
              id="profGender"
              className="form-input"
              value={gender}
              onChange={(e) => setGender(e.target.value)}
            >
              <option value="Male">Male</option>
              <option value="Female">Female</option>
              <option value="Other">Other</option>
            </select>
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setIsEditing(false)}>
              Cancel
            </button>
            <button type="submit" className="btn btn-primary">
              Save Profile
            </button>
          </div>
        </form>
      ) : (
        <div className="grid-2">
          <div className="bl-card" style={{ padding: '12px 14px' }}>
            <div style={{ fontSize: 11.5, color: 'var(--bl-text-muted)', fontWeight: 700 }}>Age</div>
            <div style={{ fontSize: 16, fontWeight: 800, marginTop: 2 }}>{currentUser.age} years</div>
          </div>
          <div className="bl-card" style={{ padding: '12px 14px' }}>
            <div style={{ fontSize: 11.5, color: 'var(--bl-text-muted)', fontWeight: 700 }}>Weight</div>
            <div style={{ fontSize: 16, fontWeight: 800, marginTop: 2 }}>{currentUser.weight} kg</div>
          </div>
          <div className="bl-card" style={{ padding: '12px 14px' }}>
            <div style={{ fontSize: 11.5, color: 'var(--bl-text-muted)', fontWeight: 700 }}>Biological Sex</div>
            <div style={{ fontSize: 16, fontWeight: 800, marginTop: 2 }}>{currentUser.gender}</div>
          </div>
          <div className="bl-card" style={{ padding: '12px 14px' }}>
            <div style={{ fontSize: 11.5, color: 'var(--bl-text-muted)', fontWeight: 700 }}>AI Privacy Filter</div>
            <div style={{ fontSize: 14, fontWeight: 800, color: 'var(--bl-forest)', marginTop: 4 }}>
              PII Scrubbing Active
            </div>
          </div>
        </div>
      )}
    </Modal>
  );
};

/* ==================== 4. SETTINGS MODAL ==================== */

export const SettingsModal: React.FC<{ onClose: () => void }> = ({ onClose }) => {
  const { setActiveModal, logout, resetDemo, showToast } = useBioLens();
  const [aiAlerts, setAiAlerts] = useState(true);
  const [piiScrub, setPiiScrub] = useState(true);
  const [biometricLock, setBiometricLock] = useState(false);

  const toggleItem = (
    label: string,
    desc: string,
    checked: boolean,
    onToggle: (next: boolean) => void
  ) => (
    <div
      className="bl-card"
      style={{
        padding: '13px 16px',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        gap: 12,
      }}
    >
      <div>
        <div style={{ fontSize: 14, fontWeight: 800 }}>{label}</div>
        <div style={{ fontSize: 12, color: 'var(--bl-text-secondary)' }}>{desc}</div>
      </div>
      <input
        type="checkbox"
        checked={checked}
        onChange={(e) => {
          onToggle(e.target.checked);
          showToast('Setting Updated', `${label} ${e.target.checked ? 'enabled' : 'disabled'}.`, 'info');
        }}
        style={{ width: 18, height: 18, accentColor: 'var(--bl-forest)', cursor: 'pointer' }}
      />
    </div>
  );

  return (
    <Modal title="Settings & Security" icon={<Settings size={22} />} onClose={onClose}>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 10, marginBottom: 18 }}>
        {toggleItem('Critical Biomarker Alerts', 'Notify when new lab values fall outside target intervals.', aiAlerts, setAiAlerts)}
        {toggleItem('Zero-PII AI Redaction', 'Strip patient identifiers before clinical assistant synthesis.', piiScrub, setPiiScrub)}
        {toggleItem('Session Passcode Lock', 'Require secondary confirmation before viewing Doctor Share tokens.', biometricLock, setBiometricLock)}
      </div>

      <div style={{ fontSize: 13, fontWeight: 800, color: 'var(--bl-text-secondary)', marginBottom: 10 }}>
        Account & Compliance
      </div>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 8, marginBottom: 20 }}>
        <button
          type="button"
          className="btn btn-secondary"
          style={{ justifyContent: 'flex-start' }}
          onClick={() => setActiveModal({ type: 'profile', editMode: true })}
        >
          <User size={16} /> Edit Personal Profile
        </button>
        <button
          type="button"
          className="btn btn-secondary"
          style={{ justifyContent: 'flex-start' }}
          onClick={() => setActiveModal({ type: 'changePassword' })}
        >
          <Lock size={16} /> Change Password
        </button>
        <button
          type="button"
          className="btn btn-secondary"
          style={{ justifyContent: 'flex-start' }}
          onClick={() => setActiveModal({ type: 'privacy' })}
        >
          <Shield size={16} /> Privacy Policy & PII Architecture
        </button>
        <button
          type="button"
          className="btn btn-secondary"
          style={{ justifyContent: 'flex-start' }}
          onClick={() => setActiveModal({ type: 'terms' })}
        >
          <FileText size={16} /> Terms of Clinical Use
        </button>
        <button
          type="button"
          className="btn btn-secondary"
          style={{ justifyContent: 'flex-start' }}
          onClick={() => setActiveModal({ type: 'support' })}
        >
          <Sparkles size={16} /> Support Desk
        </button>
      </div>

      <div style={{ display: 'flex', gap: 10, justifyContent: 'space-between', flexWrap: 'wrap' }}>
        <button
          type="button"
          className="btn btn-ghost btn-sm"
          onClick={() => {
            resetDemo();
            onClose();
            showToast('Demo Reset', 'Seed clinical data restored to initial state.', 'info');
          }}
        >
          <RotateCcw size={14} /> Reset Demo Data
        </button>
        <button
          type="button"
          className="btn btn-danger btn-sm"
          onClick={() => {
            logout();
            showToast('Signed Out', 'You have securely exited your session.', 'info');
          }}
        >
          <LogOut size={14} /> Sign Out
        </button>
      </div>
    </Modal>
  );
};

/* ==================== 5. PRIVACY & TERMS MODALS ==================== */

export const PrivacyModal: React.FC<{ onClose: () => void }> = ({ onClose }) => (
  <Modal title="Privacy & Zero-PII Policy" icon={<Shield size={22} />} onClose={onClose}>
    <div style={{ display: 'flex', flexDirection: 'column', gap: 14, fontSize: 13.5, lineHeight: 1.6 }}>
      <div className="bl-card" style={{ background: 'var(--bl-mint-light)' }}>
        <strong style={{ color: 'var(--bl-forest)' }}>Client-Side PII Redaction:</strong> Names, NIC numbers, phone
        numbers, and lab reference IDs are sanitized prior to AI assistant prompt generation.
      </div>
      <p style={{ margin: 0, color: 'var(--bl-text-secondary)' }}>
        Doctor Share passes issue short-lived read-only tokens scoped strictly to the lab reports you explicitly select.
        You may revoke any pass immediately from the Doctor Share dashboard.
      </p>
      <p style={{ margin: 0, color: 'var(--bl-text-secondary)' }}>
        Family caregiver profiles separate view-only monitoring from privileged editing permissions so minors and elderly
        dependents stay protected.
      </p>
    </div>
    <div className="modal-footer">
      <button type="button" className="btn btn-primary" onClick={onClose}>
        Close
      </button>
    </div>
  </Modal>
);

export const TermsModal: React.FC<{ onClose: () => void }> = ({ onClose }) => (
  <Modal title="Terms of Clinical Use" icon={<FileCheck2 size={22} />} onClose={onClose}>
    <div style={{ display: 'flex', flexDirection: 'column', gap: 14, fontSize: 13.5, lineHeight: 1.6 }}>
      <div className="bl-card" style={{ background: 'var(--bl-warning-light)', color: '#78350F' }}>
        <strong>Medical Disclaimer:</strong> BioLens provides informational biomarker organization, trend charting, and
        non-diagnostic AI explanations. It does not replace evaluation by a licensed physician.
      </div>
      <p style={{ margin: 0, color: 'var(--bl-text-secondary)' }}>
        Always verify digitized OCR values against your official laboratory printout before making medication or treatment
        decisions.
      </p>
    </div>
    <div className="modal-footer">
      <button type="button" className="btn btn-primary" onClick={onClose}>
        Understood
      </button>
    </div>
  </Modal>
);

/* ==================== 6. CHANGE PASSWORD MODAL ==================== */

export const ChangePasswordModal: React.FC<{ onClose: () => void }> = ({ onClose }) => {
  const { currentUser, updatePassword, showToast } = useBioLens();
  const [currentPwd, setCurrentPwd] = useState('');
  const [newPwd, setNewPwd] = useState('');
  const [confirmPwd, setConfirmPwd] = useState('');
  const [error, setError] = useState('');

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (currentPwd !== currentUser.password) {
      setError('Current password does not match.');
      return;
    }
    if (newPwd.length < 4) {
      setError('New password must be at least 4 characters.');
      return;
    }
    if (newPwd !== confirmPwd) {
      setError('New passwords do not match.');
      return;
    }
    updatePassword(newPwd);
    showToast('Password Updated', 'Your account password has been changed.', 'forest');
    onClose();
  };

  return (
    <Modal title="Change Password" icon={<Lock size={22} />} onClose={onClose}>
      <form onSubmit={handleSubmit}>
        <div className="form-group">
          <label className="form-label" htmlFor="curPwd">
            Current Password
          </label>
          <input
            id="curPwd"
            type="password"
            className="form-input"
            value={currentPwd}
            onChange={(e) => {
              setCurrentPwd(e.target.value);
              setError('');
            }}
          />
        </div>
        <div className="form-group">
          <label className="form-label" htmlFor="newPwd">
            New Password
          </label>
          <input
            id="newPwd"
            type="password"
            className="form-input"
            value={newPwd}
            onChange={(e) => {
              setNewPwd(e.target.value);
              setError('');
            }}
          />
        </div>
        <div className="form-group">
          <label className="form-label" htmlFor="cfmPwd">
            Confirm New Password
          </label>
          <input
            id="cfmPwd"
            type="password"
            className="form-input"
            value={confirmPwd}
            onChange={(e) => {
              setConfirmPwd(e.target.value);
              setError('');
            }}
          />
        </div>
        {error && (
          <div style={{ color: 'var(--bl-danger)', fontSize: 13, fontWeight: 700, marginBottom: 12 }}>{error}</div>
        )}
        <div className="modal-footer">
          <button type="button" className="btn btn-secondary" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn-primary">
            Update Password
          </button>
        </div>
      </form>
    </Modal>
  );
};
