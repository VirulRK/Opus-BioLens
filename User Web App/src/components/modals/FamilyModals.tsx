import React, { useState } from 'react';
import { AtSign, CheckCircle2, Inbox, UserPlus, X } from 'lucide-react';
import { Modal } from '../common/Modal';
import { getInitials, useBioLens } from '../../context/BioLensContext';
import type { FamilyInviteModel, UserProfileModel } from '../../types/biolens';

function cleanName(raw: string): string {
  return (raw || '').replace(/\(.*?\)/g, '').trim();
}

export const RequestCenterModal: React.FC<{ onClose: () => void }> = ({ onClose }) => {
  const { state, approvePendingRequest, denyPendingRequest, cancelSentInvite, showToast } = useBioLens();

  const accessReqs = state.sentInvites.filter((i) => i.inviteType === 'requestTheirProfile');
  const invitesSent = state.sentInvites.filter((i) => i.inviteType === 'inviteToMyProfile');

  const renderSentList = (items: FamilyInviteModel[], emptyMsg: string) => {
    if (!items.length) {
      return (
        <div
          className="bl-card"
          style={{ background: 'var(--bl-surface-soft)', color: 'var(--bl-text-muted)', fontSize: 13 }}
        >
          {emptyMsg}
        </div>
      );
    }
    return items.map((inv) => (
      <div
        key={inv.id}
        className="bl-card"
        style={{
          padding: '14px 16px',
          marginBottom: 10,
          display: 'flex',
          alignItems: 'flex-start',
          justifyContent: 'space-between',
          gap: 12,
        }}
      >
        <div>
          <div style={{ fontSize: 14.5, fontWeight: 900 }}>
            @{inv.username}{' '}
            <span style={{ fontWeight: 500, color: 'var(--bl-text-secondary)' }}>({inv.fullName})</span>
          </div>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', marginTop: 6 }}>
            <span className="pill pill-mint">
              {inv.theirRelationshipToMe} ⇄ {inv.myRelationshipToThem}
            </span>
            <span className={`pill ${inv.role === 'privileged' ? 'pill-forest' : 'pill-mint'}`}>
              {inv.role === 'privileged' ? 'Administrator' : 'View Access'}
            </span>
            <span className="pill pill-warning">Pending Acceptance</span>
          </div>
        </div>
        <button
          type="button"
          className="icon-btn"
          style={{ width: 32, height: 32 }}
          title="Cancel invite"
          onClick={() => cancelSentInvite(inv.id)}
        >
          <X size={15} />
        </button>
      </div>
    ));
  };

  return (
    <Modal title="Access & Requests" icon={<Inbox size={22} />} wide onClose={onClose}>
      <p style={{ margin: '0 0 18px', fontSize: 13.5, color: 'var(--bl-text-secondary)' }}>
        Review incoming access requests, sent access requests, and invitations.
      </p>

      <div style={{ fontSize: 15, fontWeight: 900, marginBottom: 10 }}>Incoming Access Requests</div>
      {state.pendingRequest ? (
        <div
          className="bl-card"
          style={{
            background: 'var(--bl-attention-light)',
            borderColor: 'rgba(217,119,6,0.35)',
            marginBottom: 20,
          }}
        >
          <div style={{ fontSize: 14.5, marginBottom: 14, lineHeight: 1.4 }}>
            📩 <strong>{cleanName(state.pendingRequest)}</strong> requested{' '}
            <strong style={{ color: 'var(--bl-forest)' }}>Administrator Access</strong> to your health data.
          </div>
          <div style={{ display: 'flex', gap: 10 }}>
            <button
              type="button"
              className="btn btn-sm btn-primary"
              onClick={() => {
                const reqName = cleanName(state.pendingRequest!);
                approvePendingRequest();
                onClose();
                showToast('Request Accepted', `Accepted access request from ${reqName}.`);
              }}
            >
              Approve
            </button>
            <button
              type="button"
              className="btn btn-sm btn-outline"
              onClick={() => {
                const reqName = cleanName(state.pendingRequest!);
                denyPendingRequest();
                onClose();
                showToast('Request Declined', `Declined access request from ${reqName}.`, 'warning');
              }}
            >
              Decline
            </button>
          </div>
        </div>
      ) : (
        <div
          className="bl-card"
          style={{
            background: 'var(--bl-surface-soft)',
            color: 'var(--bl-text-muted)',
            fontSize: 13,
            marginBottom: 20,
          }}
        >
          No pending incoming requests.
        </div>
      )}

      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 }}>
        <strong style={{ fontSize: 15 }}>Requests Sent for Access</strong>
        {accessReqs.length > 0 && <span className="pill pill-mint">{accessReqs.length} Sent</span>}
      </div>
      {renderSentList(accessReqs, 'No requests sent for access approval.')}

      <div
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          margin: '18px 0 10px',
        }}
      >
        <strong style={{ fontSize: 15 }}>Invitations to My Profile</strong>
        {invitesSent.length > 0 && <span className="pill pill-mint">{invitesSent.length} Sent</span>}
      </div>
      {renderSentList(invitesSent, 'No invitations sent to view your profile.')}
    </Modal>
  );
};

function calcAge(dobStr: string): number {
  const d = new Date(`${dobStr}T00:00:00`);
  if (Number.isNaN(d.getTime())) return 0;
  const now = new Date();
  let age = now.getFullYear() - d.getFullYear();
  if (now.getMonth() < d.getMonth() || (now.getMonth() === d.getMonth() && now.getDate() < d.getDate())) {
    age--;
  }
  return Math.max(0, age);
}

export const AddFamilyModal: React.FC<{ initialTab?: number; onClose: () => void }> = ({
  initialTab = 0,
  onClose,
}) => {
  const {
    state,
    searchUsersByUsername,
    getComplementaryRelationship,
    addChildProfile,
    sendFamilyInvite,
    showToast,
  } = useBioLens();

  const [activeTab, setActiveTab] = useState(initialTab);
  const [usernameQuery, setUsernameQuery] = useState('');
  const [selectedUser, setSelectedUser] = useState<UserProfileModel | null>(null);
  const [selectedRel, setSelectedRel] = useState('Mother');
  const [isCustomRel, setIsCustomRel] = useState(false);
  const [customTheirRel, setCustomTheirRel] = useState('');
  const [customMyRel, setCustomMyRel] = useState('');
  const [asAdmin, setAsAdmin] = useState(true);

  const [childName, setChildName] = useState('');
  const [childGender, setChildGender] = useState('Male');
  const [childDob, setChildDob] = useState('2020-01-15');
  const [childBlood, setChildBlood] = useState('A+');

  const isInvite = activeTab === 0;
  const isChild = activeTab === 2;
  const matches = usernameQuery && !selectedUser ? searchUsersByUsername(usernameQuery) : [];
  const resolvedTheir = isCustomRel ? customTheirRel.trim() : selectedRel;
  const autoRecip = getComplementaryRelationship(resolvedTheir);
  const recip = isCustomRel && customMyRel.trim() ? customMyRel.trim() : autoRecip;

  return (
    <Modal title="Add or Invite Family Member" icon={<UserPlus size={22} />} wide onClose={onClose}>
      <div
        className="segmented"
        style={{ width: '100%', display: 'grid', gridTemplateColumns: 'repeat(3,1fr)', marginBottom: 20 }}
      >
        <button
          type="button"
          className={`segmented-btn ${activeTab === 0 ? 'active' : ''}`}
          style={{ justifyContent: 'center' }}
          onClick={() => setActiveTab(0)}
        >
          Invite to My Profile
        </button>
        <button
          type="button"
          className={`segmented-btn ${activeTab === 1 ? 'active' : ''}`}
          style={{ justifyContent: 'center' }}
          onClick={() => setActiveTab(1)}
        >
          Request Access
        </button>
        <button
          type="button"
          className={`segmented-btn ${activeTab === 2 ? 'active' : ''}`}
          style={{ justifyContent: 'center' }}
          onClick={() => setActiveTab(2)}
        >
          Create Child Profile
        </button>
      </div>

      {isChild ? (
        <>
          <div className="field-group">
            <label className="field-label">Child's Full Name</label>
            <input
              type="text"
              className="bl-input"
              placeholder="e.g., Kavindu Perera"
              value={childName}
              onChange={(e) => setChildName(e.target.value)}
            />
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3,1fr)', gap: 12 }}>
            <div className="field-group">
              <label className="field-label">Gender</label>
              <select
                className="bl-select"
                value={childGender}
                onChange={(e) => setChildGender(e.target.value)}
              >
                {['Male', 'Female', 'Other'].map((g) => (
                  <option key={g} value={g}>
                    {g}
                  </option>
                ))}
              </select>
            </div>
            <div className="field-group">
              <label className="field-label">Date of Birth ({calcAge(childDob)} yrs)</label>
              <input
                type="date"
                className="bl-input"
                value={childDob}
                onChange={(e) => setChildDob(e.target.value)}
              />
            </div>
            <div className="field-group">
              <label className="field-label">Blood Group</label>
              <select
                className="bl-select"
                value={childBlood}
                onChange={(e) => setChildBlood(e.target.value)}
              >
                {['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-', 'Not Known'].map((b) => (
                  <option key={b} value={b}>
                    {b}
                  </option>
                ))}
              </select>
            </div>
          </div>
          <button
            type="button"
            className="btn btn-primary btn-lg btn-block"
            style={{ marginTop: 8 }}
            onClick={() => {
              if (!childName.trim()) {
                showToast('Missing Name', "Please enter the child's full name.", 'warning');
                return;
              }
              addChildProfile({
                name: childName,
                relationship: 'Child',
                dob: childDob,
                gender: childGender,
                bloodType: childBlood,
              });
              onClose();
              showToast('Child Profile Created', `Added ${childName} (${childGender}, ${calcAge(childDob)} yrs).`);
            }}
          >
            <CheckCircle2 size={18} /> Create Child Profile
          </button>
        </>
      ) : (
        <>
          <div className="field-group">
            <label className="field-label">
              {isInvite ? 'Search Person to Invite' : 'Search Profile to Request Access From'}
            </label>
            <div className="input-wrap">
              <span className="input-icon">
                <AtSign size={18} />
              </span>
              <input
                type="text"
                className="bl-input with-icon"
                placeholder="Type username (e.g. nimal_p, kamala_p, dilini_s)"
                value={usernameQuery}
                onChange={(e) => {
                  const val = e.target.value;
                  setUsernameQuery(val);
                  const clean = val.trim().replace(/^@/, '').toLowerCase();
                  const exact = state.accounts.find((u) => u.username.toLowerCase() === clean);
                  setSelectedUser(exact || null);
                }}
              />
            </div>
          </div>

          {selectedUser ? (
            <div
              className="bl-card"
              style={{
                background: 'var(--bl-mint)',
                borderColor: 'rgba(27,94,32,0.28)',
                padding: '12px 14px',
                display: 'flex',
                alignItems: 'center',
                gap: 12,
                marginBottom: 14,
              }}
            >
              <div className="avatar" style={{ width: 38, height: 38, fontSize: 13 }}>
                {getInitials(selectedUser.fullName)}
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 14, fontWeight: 900, color: 'var(--bl-forest)' }}>
                  @{selectedUser.username} ✓
                </div>
                <div style={{ fontSize: 12.5, color: 'var(--bl-text-secondary)', fontWeight: 600 }}>
                  {selectedUser.fullName}
                </div>
              </div>
              <button
                type="button"
                className="icon-btn"
                style={{ width: 30, height: 30 }}
                onClick={() => {
                  setSelectedUser(null);
                  setUsernameQuery('');
                }}
              >
                <X size={14} />
              </button>
            </div>
          ) : (
            matches.length > 0 && (
              <div className="bl-card" style={{ padding: 6, marginBottom: 14, maxHeight: 170, overflowY: 'auto' }}>
                {matches.map((u) => (
                  <button
                    key={u.username}
                    type="button"
                    style={{
                      width: '100%',
                      display: 'flex',
                      alignItems: 'center',
                      gap: 10,
                      padding: '8px 10px',
                      borderRadius: 12,
                      textAlign: 'left',
                    }}
                    onClick={() => {
                      setSelectedUser(u);
                      setUsernameQuery(u.username);
                    }}
                  >
                    <div className="avatar" style={{ width: 32, height: 32, fontSize: 11 }}>
                      {getInitials(u.fullName)}
                    </div>
                    <div style={{ flex: 1 }}>
                      <div style={{ fontSize: 13.5, fontWeight: 800, color: 'var(--bl-forest)' }}>
                        @{u.username}
                      </div>
                      <div style={{ fontSize: 12, color: 'var(--bl-text-secondary)' }}>{u.fullName}</div>
                    </div>
                  </button>
                ))}
              </div>
            )
          )}

          <div className="bl-card-tinted" style={{ padding: 16, marginBottom: 16 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 }}>
              <strong style={{ fontSize: 13.5 }}>Who is this person to you?</strong>
              <button
                type="button"
                className="section-link"
                style={{ fontSize: 12 }}
                onClick={() => setIsCustomRel((v) => !v)}
              >
                {isCustomRel ? 'Choose from list' : 'Type custom'}
              </button>
            </div>
            {!isCustomRel ? (
              <select
                className="bl-select"
                value={selectedRel}
                onChange={(e) => setSelectedRel(e.target.value)}
              >
                {['Mother', 'Father', 'Spouse', 'Son', 'Daughter', 'Brother', 'Sister', 'Grandparent', 'Guardian'].map(
                  (r) => (
                    <option key={r} value={r}>
                      {r}
                    </option>
                  )
                )}
              </select>
            ) : (
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
                <input
                  type="text"
                  className="bl-input"
                  placeholder="Their role (e.g. Aunt)"
                  value={customTheirRel}
                  onChange={(e) => setCustomTheirRel(e.target.value)}
                />
                <input
                  type="text"
                  className="bl-input"
                  placeholder="Your role (e.g. Nephew)"
                  value={customMyRel}
                  onChange={(e) => setCustomMyRel(e.target.value)}
                />
              </div>
            )}
            <div style={{ marginTop: 10, fontSize: 12.5, color: 'var(--bl-text-secondary)' }}>
              Reciprocal role:{' '}
              <strong style={{ color: 'var(--bl-forest)' }}>
                {resolvedTheir || '...'} ⇄ {recip}
              </strong>
            </div>
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10, marginBottom: 18 }}>
            <button
              type="button"
              className="bl-card"
              style={{
                padding: 12,
                textAlign: 'left',
                borderColor: asAdmin ? 'var(--bl-forest)' : 'var(--bl-border)',
                background: asAdmin ? 'var(--bl-mint)' : '#fff',
              }}
              onClick={() => setAsAdmin(true)}
            >
              <div style={{ fontSize: 13.5, fontWeight: 800, color: asAdmin ? 'var(--bl-forest)' : 'var(--bl-text)' }}>
                Administrator
              </div>
              <div style={{ fontSize: 12, color: 'var(--bl-text-secondary)', marginTop: 2 }}>
                Upload, goals &amp; AI chat
              </div>
            </button>
            <button
              type="button"
              className="bl-card"
              style={{
                padding: 12,
                textAlign: 'left',
                borderColor: !asAdmin ? 'var(--bl-forest)' : 'var(--bl-border)',
                background: !asAdmin ? 'var(--bl-mint)' : '#fff',
              }}
              onClick={() => setAsAdmin(false)}
            >
              <div style={{ fontSize: 13.5, fontWeight: 800, color: !asAdmin ? 'var(--bl-forest)' : 'var(--bl-text)' }}>
                View Access
              </div>
              <div style={{ fontSize: 12, color: 'var(--bl-text-secondary)', marginTop: 2 }}>
                Read-only reports &amp; trends
              </div>
            </button>
          </div>

          <button
            type="button"
            className="btn btn-primary btn-lg btn-block"
            onClick={() => {
              const targetUsername = selectedUser
                ? selectedUser.username
                : usernameQuery.trim().replace(/^@/, '');
              if (!targetUsername) {
                showToast('Username Required', 'Please search or enter a username.', 'warning');
                return;
              }
              sendFamilyInvite({
                username: targetUsername,
                fullName: selectedUser ? selectedUser.fullName : targetUsername,
                inviteType: isInvite ? 'inviteToMyProfile' : 'requestTheirProfile',
                theirRelationshipToMe: resolvedTheir || 'Family Member',
                myRelationshipToThem: recip,
                role: asAdmin ? 'privileged' : 'viewOnly',
              });
              onClose();
              showToast(
                isInvite ? 'Invitation Sent' : 'Access Requested',
                `Sent to @${targetUsername} (${asAdmin ? 'Administrator' : 'View Access'}).`
              );
            }}
          >
            {isInvite ? 'Send Family Invite' : 'Send Caregiver Request'}
          </button>
        </>
      )}
    </Modal>
  );
};
