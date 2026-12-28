import React from 'react';
import { useBioLens } from '../../context/BioLensContext';

export const CaregiverBanner: React.FC = () => {
  const { switchedProfile, switchBackToSelf } = useBioLens();
  if (!switchedProfile) return null;

  let bannerText = `⚙️ Managing: ${switchedProfile.name} (Privileged)`;
  if (switchedProfile.role === 'viewOnly') {
    bannerText = `👁️ Viewing: ${switchedProfile.name} (View-Only)`;
  } else if (switchedProfile.role === 'dependent') {
    bannerText = `🛡️ Dependent: ${switchedProfile.name}`;
  }

  return (
    <div className={`caregiver-banner ${switchedProfile.role}`}>
      <div className="caregiver-banner-left">
        <span style={{ whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
          {bannerText}
        </span>
      </div>
      <button type="button" className="caregiver-banner-btn" onClick={switchBackToSelf}>
        Switch Back
      </button>
    </div>
  );
};
