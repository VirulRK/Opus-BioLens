import React from 'react';
import { ArrowRight, FileText, HeartPulse } from 'lucide-react';
import { useBioLens } from '../context/BioLensContext';

const PILLARS = [
  {
    num: '1',
    title: 'Keep your reports together',
    desc: 'Consolidate scattered PDFs, paper photos, and direct digital lab deliveries.',
  },
  {
    num: '2',
    title: 'Understand your results safely',
    desc: 'Automatic PII anonymization protects your identity before plain-language AI analysis.',
  },
  {
    num: '3',
    title: 'Track your health over time',
    desc: 'Plot multi-report biomarker trends against lab reference ranges and personal goals.',
  },
  {
    num: '4',
    title: 'Share unbiased lab records',
    desc: 'Generate expiring QR passes for doctors and manage dependent or elderly profiles.',
  },
];

export const OnboardingPage: React.FC = () => {
  const { setScreen, loginUser } = useBioLens();

  return (
    <div className="ambient-canvas">
      <div className="onboarding-page">
        <header className="onboarding-topbar">
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <div className="brand-mark">
              <HeartPulse size={22} />
            </div>
            <span style={{ fontSize: 18, fontWeight: 900, letterSpacing: 2, color: 'var(--bl-forest)' }}>
              BIOLENS
            </span>
          </div>
          <button
            type="button"
            className="btn btn-outline"
            style={{ borderRadius: 999 }}
            onClick={() => setScreen('login')}
          >
            Skip <ArrowRight size={16} />
          </button>
        </header>

        <main className="onboarding-grid">
          <div>
            <div
              style={{
                width: 74,
                height: 74,
                borderRadius: 24,
                background: 'var(--bl-mint)',
                color: 'var(--bl-forest)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                marginBottom: 22,
                boxShadow: '0 8px 22px rgba(27,94,32,0.1)',
              }}
            >
              <FileText size={34} />
            </div>

            <h1
              style={{
                margin: '0 0 14px',
                fontSize: 40,
                fontWeight: 900,
                lineHeight: 1.15,
                letterSpacing: -0.9,
                color: 'var(--bl-text)',
              }}
            >
              Your health information,
              <br />
              organized in one place.
            </h1>

            <div className="pill pill-mint" style={{ padding: '8px 16px', fontSize: 13.5, marginBottom: 26 }}>
              Receive → Understand → Track → Share
            </div>

            <div style={{ display: 'flex', alignItems: 'center', gap: 14, flexWrap: 'wrap', marginBottom: 18 }}>
              <button
                type="button"
                className="btn btn-primary btn-lg"
                style={{ padding: '16px 30px', borderRadius: 999 }}
                onClick={() => setScreen('login')}
              >
                Go to my dashboard <ArrowRight size={18} />
              </button>
              <button
                type="button"
                className="btn btn-mint btn-lg"
                style={{ padding: '16px 24px', borderRadius: 999 }}
                onClick={() => loginUser('randinu', 'password123')}
              >
                Instant Demo Login
              </button>
            </div>

            <div style={{ fontSize: 13, color: 'var(--bl-text-muted)', fontWeight: 600 }}>
              Compliant with Sri Lanka PDPA • Privacy &amp; Terms
            </div>
          </div>

          <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
            {PILLARS.map((p) => (
              <div
                key={p.num}
                className="bl-card"
                style={{ padding: 20, display: 'flex', alignItems: 'flex-start', gap: 16 }}
              >
                <div
                  style={{
                    width: 38,
                    height: 38,
                    borderRadius: '50%',
                    background: 'var(--bl-mint)',
                    color: 'var(--bl-forest)',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    fontWeight: 900,
                    fontSize: 16,
                    flexShrink: 0,
                  }}
                >
                  {p.num}
                </div>
                <div>
                  <div style={{ fontSize: 16, fontWeight: 800, color: 'var(--bl-text)', marginBottom: 4 }}>
                    {p.title}
                  </div>
                  <div style={{ fontSize: 14, color: 'var(--bl-text-secondary)', lineHeight: 1.45 }}>
                    {p.desc}
                  </div>
                </div>
              </div>
            ))}
          </div>
        </main>
      </div>
    </div>
  );
};
