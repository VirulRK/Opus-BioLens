import React from 'react';
import { FileText, Home, QrCode, Sparkles, Users } from 'lucide-react';
import { useBioLens } from '../../context/BioLensContext';
import type { BioLensTab } from '../../types/biolens';

export const MobileBottomNav: React.FC = () => {
  const { state, setTab } = useBioLens();

  const items: Array<{ id: BioLensTab; label: string; icon: React.ReactNode }> = [
    { id: 'home', label: 'Home', icon: <Home size={20} /> },
    { id: 'reports', label: 'Reports', icon: <FileText size={20} /> },
    { id: 'chat', label: 'AI', icon: <Sparkles size={20} /> },
    { id: 'doctorShare', label: 'Share', icon: <QrCode size={20} /> },
    { id: 'family', label: 'Family', icon: <Users size={20} /> },
  ];

  return (
    <nav className="mobile-bottom-nav" aria-label="Mobile navigation">
      {items.map((item) => {
        const isActive = state.currentTab === item.id && state.screen === 'app';
        return (
          <button
            key={item.id}
            type="button"
            className={`mobile-nav-btn ${isActive ? 'active' : ''}`}
            onClick={() => setTab(item.id)}
          >
            {item.icon}
            <span>{item.label}</span>
          </button>
        );
      })}
    </nav>
  );
};
