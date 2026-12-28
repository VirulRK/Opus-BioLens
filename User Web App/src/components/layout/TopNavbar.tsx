import React from 'react';
import {
  Bell,
  FileText,
  Headphones,
  HeartPulse,
  Home,
  QrCode,
  Settings,
  Sparkles,
  Upload,
  Users,
} from 'lucide-react';
import { useBioLens } from '../../context/BioLensContext';
import type { BioLensTab } from '../../types/biolens';
import { Avatar } from '../common/Avatar';

export const TopNavbar: React.FC = () => {
  const {
    state,
    currentUser,
    switchedProfile,
    isViewOnlyMode,
    setTab,
    setActiveModal,
    showToast,
  } = useBioLens();

  const unreadCount = state.notifications.filter((n) => !n.isRead).length;
  const unreadReportsCount = state.reports.filter((r) => !state.readReportIds.includes(r.id)).length;

  const navItems: Array<{ id: BioLensTab; label: string; icon: React.ReactNode; badge?: number | null }> = [
    { id: 'home', label: 'Home', icon: <Home size={17} /> },
    { id: 'reports', label: 'Medical Reports', icon: <FileText size={17} />, badge: unreadReportsCount || null },
    { id: 'chat', label: 'AI Assistant', icon: <Sparkles size={17} /> },
    { id: 'doctorShare', label: 'Doctor Share', icon: <QrCode size={17} /> },
    {
      id: 'family',
      label: 'Family',
      icon: <Users size={17} />,
      badge: state.pendingRequest && !state.pendingRequestRead ? 1 : null,
    },
  ];

  return (
    <header className="top-navbar">
      <div className="top-navbar-inner">
        <button
          type="button"
          className="top-brand-btn"
          onClick={() => setTab('home')}
          aria-label="BioLens Home"
        >
          <div className="brand-mark">
            <HeartPulse size={21} />
          </div>
          <div>
            <div className="brand-name">BioLens</div>
            <div className="brand-sub">Lab Companion</div>
          </div>
        </button>

        <nav className="top-nav-tabs" aria-label="Primary navigation">
          {navItems.map((item) => {
            const isActive = state.currentTab === item.id && state.screen === 'app';
            return (
              <button
                key={item.id}
                type="button"
                className={`top-nav-tab ${isActive ? 'active' : ''}`}
                onClick={() => setTab(item.id)}
              >
                {item.icon}
                <span>{item.label}</span>
                {item.badge ? <span className="nav-badge">{item.badge}</span> : null}
              </button>
            );
          })}
        </nav>

        <div className="header-actions">
          <button
            type="button"
            className="btn btn-sm btn-mint"
            title="Upload Lab Report"
            style={{ borderRadius: 14, padding: '8px 12px' }}
            onClick={() => {
              if (isViewOnlyMode) {
                showToast('Upload Restricted', 'Upload is restricted in View-Only caregiver mode.', 'warning');
              } else {
                setActiveModal({ type: 'uploadReport' });
              }
            }}
          >
            <Upload size={16} />
            <span className="top-upload-label">Upload</span>
          </button>

          <button
            type="button"
            className="icon-btn"
            title="Customer Support"
            aria-label="Customer Support"
            onClick={() => setActiveModal({ type: 'support' })}
          >
            <Headphones size={18} />
          </button>

          <button
            type="button"
            className="icon-btn"
            title="Notifications"
            aria-label={unreadCount > 0 ? `Notifications (${unreadCount} unread)` : 'Notifications'}
            onClick={() => setActiveModal({ type: 'notifications' })}
          >
            <Bell size={18} />
            {unreadCount > 0 && <span className="unread-badge">{unreadCount > 9 ? '9+' : unreadCount}</span>}
          </button>

          <button
            type="button"
            className="icon-btn"
            title="Settings & Account"
            aria-label="Settings"
            onClick={() => setActiveModal({ type: 'settings' })}
          >
            <Settings size={18} />
          </button>

          <button
            type="button"
            title={switchedProfile ? switchedProfile.name : currentUser.fullName}
            aria-label="Open profile"
            style={{ borderRadius: '50%', marginLeft: 2 }}
            onClick={() => setActiveModal({ type: 'profile', editMode: false })}
          >
            <Avatar
              fullName={switchedProfile ? switchedProfile.name : currentUser.fullName}
              profileImage={switchedProfile ? null : currentUser.profileImage}
              size={40}
              showBadge
            />
          </button>
        </div>
      </div>
    </header>
  );
};
