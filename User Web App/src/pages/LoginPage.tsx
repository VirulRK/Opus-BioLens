import React, { useState } from 'react';
import { Camera, Eye, EyeOff, HeartPulse, Lock, User } from 'lucide-react';
import { Modal } from '../components/common/Modal';
import { renderPresetIcon } from '../components/common/Avatar';
import { useBioLens } from '../context/BioLensContext';
import { AVATAR_PRESETS } from '../data/mockData';

function calculateAge(dobStr: string): number {
  const d = new Date(`${dobStr}T00:00:00`);
  if (Number.isNaN(d.getTime())) return 28;
  const now = new Date();
  let age = now.getFullYear() - d.getFullYear();
  if (now.getMonth() < d.getMonth() || (now.getMonth() === d.getMonth() && now.getDate() < d.getDate())) {
    age--;
  }
  return Math.max(0, age);
}

export const LoginPage: React.FC = () => {
  const { loginUser, registerUser, setScreen } = useBioLens();

  const [isLoginMode, setIsLoginMode] = useState(true);
  const [obscurePassword, setObscurePassword] = useState(true);
  const [username, setUsername] = useState('randinu');
  const [password, setPassword] = useState('password123');
  const [fullName, setFullName] = useState('');
  const [dob, setDob] = useState('1998-05-20');
  const [gender, setGender] = useState('Male');
  const [weight, setWeight] = useState('68');
  const [selectedAvatar, setSelectedAvatar] = useState<string | null>(null);
  const [showAvatarModal, setShowAvatarModal] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);

  const activePreset = AVATAR_PRESETS.find((p) => p.key === selectedAvatar);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setErrorMessage(null);
    if (isLoginMode) {
      const err = loginUser(username, password);
      if (err) setErrorMessage(err);
    } else {
      const err = registerUser({
        fullName,
        username,
        password,
        age: String(calculateAge(dob)),
        gender,
        weight,
        profileImage: selectedAvatar,
      });
      if (err) setErrorMessage(err);
    }
  };

  return (
    <div className="ambient-canvas">
      <div className="auth-page">
        <div className="auth-card-wrap">
          <div style={{ textAlign: 'center', marginBottom: 24 }}>
            <div
              style={{
                width: 72,
                height: 72,
                borderRadius: 24,
                background: 'var(--bl-forest)',
                color: '#fff',
                display: 'inline-flex',
                alignItems: 'center',
                justifyContent: 'center',
                boxShadow: 'var(--bl-forest-shadow)',
                marginBottom: 18,
              }}
            >
              <HeartPulse size={36} />
            </div>
            <h1 style={{ margin: '0 0 6px', fontSize: 28, fontWeight: 900, letterSpacing: -0.5 }}>
              {isLoginMode ? 'Welcome to BioLens' : 'Create Account'}
            </h1>
            <p style={{ margin: 0, fontSize: 14.5, color: 'var(--bl-text-secondary)' }}>
              {isLoginMode
                ? 'Your personal longitudinal health timeline.'
                : 'Join to start tracking your biomarkers.'}
            </p>
          </div>

          <div className="bl-glass-card">
            <form onSubmit={handleSubmit}>
              {!isLoginMode && (
                <>
                  <div style={{ textAlign: 'center', marginBottom: 18 }}>
                    <button
                      type="button"
                      onClick={() => setShowAvatarModal(true)}
                      style={{
                        width: 74,
                        height: 74,
                        borderRadius: '50%',
                        background: activePreset ? activePreset.color : 'var(--bl-mint)',
                        border: '2.5px solid var(--bl-forest)',
                        color: activePreset ? '#fff' : 'var(--bl-forest)',
                        display: 'inline-flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        position: 'relative',
                      }}
                    >
                      {activePreset ? renderPresetIcon(activePreset.icon, 32) : <User size={34} />}
                      <span
                        style={{
                          position: 'absolute',
                          bottom: 0,
                          right: 0,
                          width: 24,
                          height: 24,
                          borderRadius: '50%',
                          background: 'var(--bl-forest)',
                          color: '#fff',
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'center',
                        }}
                      >
                        <Camera size={13} />
                      </span>
                    </button>
                    <div
                      style={{
                        fontSize: 12.5,
                        fontWeight: 700,
                        color: 'var(--bl-text-secondary)',
                        marginTop: 6,
                      }}
                    >
                      Profile Picture (Optional)
                    </div>
                  </div>

                  <div className="field-group">
                    <label className="field-label">Full Name</label>
                    <input
                      type="text"
                      className="bl-input"
                      placeholder="Enter your full name"
                      value={fullName}
                      onChange={(e) => setFullName(e.target.value)}
                      required
                    />
                  </div>

                  <div className="field-group">
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                      <label className="field-label">Date of Birth</label>
                      <span className="pill pill-mint">Current Age: {calculateAge(dob)} yrs</span>
                    </div>
                    <input
                      type="date"
                      className="bl-input"
                      value={dob}
                      onChange={(e) => setDob(e.target.value)}
                    />
                  </div>

                  <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
                    <div className="field-group">
                      <label className="field-label">Gender</label>
                      <select
                        className="bl-select"
                        value={gender}
                        onChange={(e) => setGender(e.target.value)}
                      >
                        <option value="Male">Male</option>
                        <option value="Female">Female</option>
                        <option value="Other">Other</option>
                      </select>
                    </div>
                    <div className="field-group">
                      <label className="field-label">Weight (kg)</label>
                      <input
                        type="number"
                        className="bl-input"
                        placeholder="e.g. 68"
                        value={weight}
                        onChange={(e) => setWeight(e.target.value)}
                      />
                    </div>
                  </div>
                </>
              )}

              <div className="field-group">
                <label className="field-label">Username</label>
                <div className="input-wrap">
                  <span className="input-icon">
                    <User size={18} />
                  </span>
                  <input
                    type="text"
                    className="bl-input with-icon"
                    placeholder="Enter your username"
                    value={username}
                    onChange={(e) => setUsername(e.target.value)}
                  />
                </div>
              </div>

              <div className="field-group">
                <label className="field-label">Password</label>
                <div className="input-wrap">
                  <span className="input-icon">
                    <Lock size={18} />
                  </span>
                  <input
                    type={obscurePassword ? 'password' : 'text'}
                    className="bl-input with-icon with-suffix"
                    placeholder="Enter your password"
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                  />
                  <button
                    type="button"
                    className="input-suffix-btn"
                    onClick={() => setObscurePassword((v) => !v)}
                    aria-label="Toggle password visibility"
                  >
                    {obscurePassword ? <EyeOff size={18} /> : <Eye size={18} />}
                  </button>
                </div>
              </div>

              {errorMessage && (
                <div
                  className="bl-card"
                  style={{
                    background: 'var(--bl-danger-light)',
                    borderColor: 'rgba(220,38,38,0.3)',
                    color: 'var(--bl-danger)',
                    fontSize: 13,
                    fontWeight: 700,
                    padding: '10px 14px',
                    marginBottom: 14,
                  }}
                >
                  {errorMessage}
                </div>
              )}

              <button type="submit" className="btn btn-primary btn-lg btn-block" style={{ marginTop: 6 }}>
                {isLoginMode ? 'Log In' : 'Create Account'}
              </button>
            </form>

            {isLoginMode && (
              <div style={{ marginTop: 16, textAlign: 'center' }}>
                <div
                  style={{
                    fontSize: 13,
                    color: 'var(--bl-text-muted)',
                    fontStyle: 'italic',
                    marginBottom: 10,
                  }}
                >
                  Demo Login: <strong>randinu</strong> / <strong>password123</strong>
                </div>
                <button
                  type="button"
                  className="btn btn-sm btn-mint"
                  onClick={() => {
                    setUsername('randinu');
                    setPassword('password123');
                  }}
                >
                  Fill Demo Credentials
                </button>
              </div>
            )}
          </div>

          <div
            style={{
              textAlign: 'center',
              marginTop: 20,
              fontSize: 14,
              color: 'var(--bl-text-secondary)',
            }}
          >
            {isLoginMode ? "Don't have an account?" : 'Already have an account?'}
            <button
              type="button"
              style={{ fontWeight: 800, color: 'var(--bl-forest)', marginLeft: 6 }}
              onClick={() => {
                setIsLoginMode((m) => !m);
                setErrorMessage(null);
                if (isLoginMode) {
                  setUsername('');
                  setPassword('');
                } else {
                  setUsername('randinu');
                  setPassword('password123');
                }
              }}
            >
              {isLoginMode ? 'Sign Up' : 'Log In'}
            </button>
          </div>
          <div style={{ textAlign: 'center', marginTop: 10 }}>
            <button
              type="button"
              style={{ fontSize: 13, fontWeight: 700, color: 'var(--bl-text-muted)' }}
              onClick={() => setScreen('onboarding')}
            >
              ← Back to Overview
            </button>
          </div>
        </div>
      </div>

      {showAvatarModal && (
        <Modal
          title="Choose Profile Avatar"
          icon={<Camera size={21} />}
          onClose={() => setShowAvatarModal(false)}
        >
          <div
            style={{
              display: 'flex',
              gap: 14,
              flexWrap: 'wrap',
              justifyContent: 'center',
              marginBottom: 18,
            }}
          >
            {AVATAR_PRESETS.map((p) => (
              <button
                key={p.key}
                type="button"
                onClick={() => {
                  setSelectedAvatar(p.key);
                  setShowAvatarModal(false);
                }}
                style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 6 }}
              >
                <div
                  style={{
                    width: 56,
                    height: 56,
                    borderRadius: '50%',
                    background: p.color,
                    color: '#fff',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    border: `3px solid ${selectedAvatar === p.key ? 'var(--bl-forest)' : 'transparent'}`,
                  }}
                >
                  {renderPresetIcon(p.icon, 26)}
                </div>
                <span style={{ fontSize: 12, fontWeight: 700 }}>{p.label}</span>
              </button>
            ))}
          </div>
          <button
            type="button"
            className="btn btn-outline btn-block"
            onClick={() => {
              setSelectedAvatar(null);
              setShowAvatarModal(false);
            }}
          >
            Use Default Initials
          </button>
        </Modal>
      )}
    </div>
  );
};
