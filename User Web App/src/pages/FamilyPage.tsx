import React, { useState } from 'react';
import { ArrowRight, Check, Eye, Inbox, Plus, ShieldCheck, Trash2, Users } from 'lucide-react';
import { Modal } from '../components/common/Modal';
import { getInitials, useBioLens } from '../context/BioLensContext';
import type { FamilyProfileModel } from '../types/biolens';

const CARD_TINTS = ['var(--bl-mint)', 'var(--bl-surface-tinted)', 'var(--bl-surface-soft)', '#FFFFFF'];

function cleanName(raw: string): string {
  return (raw || '').replace(/\(.*?\)/g, '').trim();
}

export const FamilyPage: React.FC = () => {
  const {
    state,
    switchedProfile,
    switchProfile,
    switchBackToSelf,
    removeFamilyProfile,
    updateDependentProfile,
    setActiveModal,
    showToast,
  } = useBioLens();

  const [removeTarget, setRemoveTarget] = useState<FamilyProfileModel | null>(null);
  const [depName, setDepName] = useState('');
  const [depDob, setDepDob] = useState('2020-01-15');
  const [depRel, setDepRel] = useState('');
  const [depLoadedId, setDepLoadedId] = useState<string | null>(null);

  if (switchedProfile) {
    if (switchedProfile.role === 'viewOnly') {
      return (
        <div className="page-container">
          <div className="bl-card" style={{ maxWidth: 740, padding: 28 }}>
            <span className="pill pill-warning" style={{ marginBottom: 14 }}>
              ACTIVE CAREGIVER SESSION • VIEW-ONLY SCOPE
            </span>
            <h1 style={{ margin: '0 0 18px', fontSize: 26, fontWeight: 900 }}>{switchedProfile.name}</h1>

            <div
              className="bl-card"
              style={{
                background: 'var(--bl-bg)',
                padding: 20,
                marginBottom: 22,
                display: 'flex',
                flexDirection: 'column',
                gap: 16,
              }}
            >
              <div>
                <div style={{ fontSize: 15, fontWeight: 800, color: 'var(--bl-forest)', marginBottom: 6 }}>
                  ✅ Allowed in View-Only Mode:
                </div>
                <div style={{ fontSize: 14, color: 'var(--bl-text-secondary)', paddingLeft: 24 }}>
                  • View Dashboard Stats, Lab Reports, AI Summaries &amp; Biomarker Trends.
                </div>
              </div>
              <div>
                <div style={{ fontSize: 15, fontWeight: 800, color: 'var(--bl-attention)', marginBottom: 6 }}>
                  🔒 Restricted in View-Only Mode:
                </div>
                <div style={{ fontSize: 14, color: 'var(--bl-text-secondary)', paddingLeft: 24 }}>
                  • Uploading reports, modifying goals, prompting AI Chat, and generating Doctor QR passes are locked.
                </div>
              </div>
              <div>
                <div style={{ fontSize: 15, fontWeight: 800, color: 'var(--bl-danger)', marginBottom: 6 }}>
                  🛡️ Identity Protection Rule:
                </div>
                <div style={{ fontSize: 14, color: 'var(--bl-text-secondary)', paddingLeft: 24 }}>
                  • Personal credentials (Name, Email, Security settings) are strictly confidential and read-only.
                </div>
              </div>
            </div>

            <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap' }}>
              <button
                type="button"
                className="btn btn-primary btn-lg"
                onClick={() =>
                  showToast(
                    'Upgrade Request Sent',
                    `Requested full administrator access from ${switchedProfile.name}.`
                  )
                }
              >
                Request Full Access from {switchedProfile.name.split(' ')[0]}
              </button>
              <button type="button" className="btn btn-outline btn-lg" onClick={switchBackToSelf}>
                Switch Back to My Account
              </button>
            </div>
          </div>
        </div>
      );
    }

    if (switchedProfile.role === 'dependent') {
      if (depLoadedId !== switchedProfile.id) {
        setDepLoadedId(switchedProfile.id);
        setDepName(switchedProfile.name);
        setDepDob(switchedProfile.dob || '2020-01-15');
        setDepRel(switchedProfile.relationship);
      }

      return (
        <div className="page-container">
          <div className="bl-card" style={{ maxWidth: 700, padding: 28 }}>
            <span className="pill pill-mint" style={{ marginBottom: 14 }}>
              CAREGIVER-MANAGED DEPENDENT
            </span>
            <h1 style={{ margin: '0 0 8px', fontSize: 24, fontWeight: 900 }}>
              Editable Dependent Profile Details
            </h1>
            <p
              style={{
                margin: '0 0 22px',
                fontSize: 14,
                color: 'var(--bl-text-secondary)',
                lineHeight: 1.45,
              }}
            >
              Because you manage this dependent sub-profile, you have full administrative permission to edit
              their details:
            </p>

            <div className="field-group">
              <label className="field-label">Dependent Full Name</label>
              <input
                type="text"
                className="bl-input"
                value={depName}
                onChange={(e) => setDepName(e.target.value)}
              />
            </div>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 14 }}>
              <div className="field-group">
                <label className="field-label">Date of Birth</label>
                <input
                  type="date"
                  className="bl-input"
                  value={depDob}
                  onChange={(e) => setDepDob(e.target.value)}
                />
              </div>
              <div className="field-group">
                <label className="field-label">Relationship</label>
                <input
                  type="text"
                  className="bl-input"
                  value={depRel}
                  onChange={(e) => setDepRel(e.target.value)}
                />
              </div>
            </div>

            <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap', marginTop: 8 }}>
              <button
                type="button"
                className="btn btn-primary btn-lg"
                onClick={() => {
                  updateDependentProfile(switchedProfile.id, depName, depDob, depRel);
                  showToast('Dependent Updated', 'Dependent profile details saved successfully.');
                }}
              >
                <Check size={18} /> Save Profile Changes
              </button>
              <button type="button" className="btn btn-outline btn-lg" onClick={switchBackToSelf}>
                Switch Back to My Account
              </button>
            </div>
          </div>
        </div>
      );
    }

    return (
      <div className="page-container">
        <div className="bl-card" style={{ maxWidth: 680, padding: 28 }}>
          <span className="pill pill-info" style={{ marginBottom: 14 }}>
            ADMINISTRATOR SESSION
          </span>
          <h1 style={{ margin: '0 0 10px', fontSize: 24, fontWeight: 900 }}>
            Managing: {cleanName(switchedProfile.name)} (Administrator)
          </h1>
          <p
            style={{
              margin: '0 0 22px',
              fontSize: 14.5,
              color: 'var(--bl-text-secondary)',
              lineHeight: 1.5,
            }}
          >
            You have full authorized access to upload reports, set goals, and consult AI Chat on behalf of
            this family member.
          </p>
          <button type="button" className="btn btn-primary btn-lg" onClick={switchBackToSelf}>
            Switch Back to My Account
          </button>
        </div>
      </div>
    );
  }

  const accessible = state.familyProfiles.filter((p) => p.iHaveAccess);
  const granted = state.familyProfiles.filter((p) => p.hasAccessToMe);
  const hasPending = Boolean(state.pendingRequest) || state.sentInvites.length > 0;

  const renderProfileCard = (p: FamilyProfileModel, idx: number) => {
    const isAdmin = p.role === 'privileged' || p.role === 'dependent';
    const bg = CARD_TINTS[idx % CARD_TINTS.length];
    return (
      <div
        key={p.id}
        className="bl-card"
        style={{
          background: bg,
          padding: 18,
          display: 'flex',
          alignItems: 'center',
          gap: 14,
          borderColor: 'rgba(27,94,32,0.16)',
          marginBottom: 12,
        }}
      >
        <div className="avatar" style={{ width: 50, height: 50, background: 'var(--bl-forest)', fontSize: 16 }}>
          {getInitials(p.name)}
        </div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ fontSize: 16, fontWeight: 900, color: 'var(--bl-text)' }}>{cleanName(p.name)}</div>
          {p.username && (
            <div style={{ fontSize: 12, fontWeight: 700, color: 'var(--bl-forest)', marginTop: 1 }}>
              @{p.username}
            </div>
          )}
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap', marginTop: 8 }}>
            <span
              className="pill"
              style={{
                background: 'rgba(255,255,255,0.88)',
                border: '1px solid var(--bl-border)',
                color: 'var(--bl-forest)',
              }}
            >
              <Users size={13} /> {p.relationship}
            </span>
            <span className={`pill ${isAdmin ? 'pill-forest' : 'pill-mint'}`}>
              {isAdmin ? <ShieldCheck size={13} /> : <Eye size={13} />}
              {p.role === 'dependent' ? 'Dependent Admin' : isAdmin ? 'Administrator' : 'View Access'}
            </span>
            {p.bloodType && <span className="pill pill-danger">{p.bloodType}</span>}
          </div>
        </div>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexShrink: 0 }}>
          {p.iHaveAccess && (
            <button
              type="button"
              className="btn btn-sm btn-primary"
              onClick={() => switchProfile(p.id)}
            >
              Switch <ArrowRight size={14} />
            </button>
          )}
          <button
            type="button"
            className="icon-btn"
            style={{ width: 36, height: 36, color: 'var(--bl-danger)' }}
            title="Remove / Revoke"
            aria-label="Remove profile"
            onClick={() => setRemoveTarget(p)}
          >
            <Trash2 size={15} />
          </button>
        </div>
      </div>
    );
  };

  return (
    <div className="page-container">
      <div className="page-title-block">
        <div className="page-title-row">
          <div>
            <h1 className="page-title">Family</h1>
            <p className="page-subtitle">Manage health profiles and delegated caregiver access</p>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <button
              type="button"
              className="icon-btn"
              style={{
                borderRadius: 14,
                borderColor: state.pendingRequest ? 'var(--bl-warning)' : 'var(--bl-border)',
              }}
              title="Access & Requests"
              onClick={() => setActiveModal({ type: 'requestCenter' })}
            >
              <Inbox size={20} />
              {hasPending && (
                <span className={`unread-dot ${state.pendingRequest ? 'danger' : ''}`} />
              )}
            </button>
            <button
              type="button"
              className="btn btn-primary"
              style={{ borderRadius: 14 }}
              onClick={() => setActiveModal({ type: 'addFamily', initialTab: 0 })}
            >
              <Plus size={18} /> Add / Invite
            </button>
          </div>
        </div>
      </div>

      <div className="split-layout">
        <section>
          <div className="section-header">
            <h3 className="section-title">What I have access to</h3>
            <span className="pill pill-mint">{accessible.length}</span>
          </div>
          {accessible.length === 0 ? (
            <div className="bl-card" style={{ color: 'var(--bl-text-secondary)', fontSize: 13.5 }}>
              No external or dependent profiles you have access to yet.
            </div>
          ) : (
            accessible.map((p, i) => renderProfileCard(p, i))
          )}
        </section>

        <section>
          <div className="section-header">
            <h3 className="section-title">What other profiles have access to my profile</h3>
            <span className="pill pill-mint">{granted.length}</span>
          </div>
          {granted.length === 0 ? (
            <div className="bl-card" style={{ color: 'var(--bl-text-secondary)', fontSize: 13.5 }}>
              No other family profiles have access to your health records.
            </div>
          ) : (
            granted.map((p, i) => renderProfileCard(p, i + 2))
          )}
        </section>
      </div>

      {removeTarget && (
        <Modal
          title={removeTarget.hasAccessToMe ? 'Revoke Access' : 'Remove Profile'}
          icon={<Trash2 size={20} />}
          onClose={() => setRemoveTarget(null)}
        >
          <p style={{ margin: '0 0 20px', fontSize: 14.5, color: 'var(--bl-text-secondary)', lineHeight: 1.45 }}>
            Are you sure you want to {removeTarget.hasAccessToMe ? 'revoke access for' : 'remove'}{' '}
            <strong>{cleanName(removeTarget.name)}</strong>?
          </p>
          <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 10 }}>
            <button type="button" className="btn btn-outline" onClick={() => setRemoveTarget(null)}>
              Cancel
            </button>
            <button
              type="button"
              className="btn btn-danger"
              onClick={() => {
                removeFamilyProfile(removeTarget.id);
                showToast('Updated Family Access', `${cleanName(removeTarget.name)} removed.`, 'warning');
                setRemoveTarget(null);
              }}
            >
              Confirm
            </button>
          </div>
        </Modal>
      )}
    </div>
  );
};
