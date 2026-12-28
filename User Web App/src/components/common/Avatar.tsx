import React, { useState } from 'react';
import { Footprints, Heart, Leaf, Smile, Sparkles } from 'lucide-react';
import { AVATAR_PRESETS } from '../../data/mockData';
import { getInitials } from '../../context/BioLensContext';
import type { AvatarPreset } from '../../types/biolens';

interface AvatarProps {
  fullName: string;
  profileImage?: string | null;
  size?: number;
  showBadge?: boolean;
}

export function renderPresetIcon(icon: AvatarPreset['icon'], size: number) {
  switch (icon) {
    case 'spa':
      return <Leaf size={size} />;
    case 'run':
      return <Footprints size={size} />;
    case 'heart':
      return <Heart size={size} />;
    case 'zen':
      return <Sparkles size={size} />;
    case 'smile':
      return <Smile size={size} />;
  }
}

export const Avatar: React.FC<AvatarProps> = ({
  fullName,
  profileImage,
  size = 44,
  showBadge = false,
}) => {
  const [imgFailed, setImgFailed] = useState(false);
  const preset = profileImage ? AVATAR_PRESETS.find((p) => p.key === profileImage) : undefined;
  const isUrl =
    !preset &&
    Boolean(profileImage) &&
    (profileImage!.startsWith('http://') || profileImage!.startsWith('https://')) &&
    !imgFailed;

  const bg = preset ? preset.color : 'var(--bl-forest)';

  return (
    <div className="avatar" style={{ width: size, height: size, background: bg }}>
      {preset ? (
        renderPresetIcon(preset.icon, Math.round(size * 0.5))
      ) : isUrl ? (
        <img src={profileImage!} alt={fullName} onError={() => setImgFailed(true)} />
      ) : (
        <span style={{ fontSize: Math.round(size * 0.36), letterSpacing: -0.4 }}>
          {getInitials(fullName)}
        </span>
      )}
      {showBadge && <span className="avatar-online-dot" />}
    </div>
  );
};
