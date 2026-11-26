import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class AvatarPreset {
  final String key;
  final String label;
  final IconData icon;
  final Color backgroundColor;

  const AvatarPreset({
    required this.key,
    required this.label,
    required this.icon,
    required this.backgroundColor,
  });
}

const List<AvatarPreset> kAvatarPresets = [
  AvatarPreset(
    key: 'preset_wellness',
    label: 'Wellness',
    icon: Icons.spa_rounded,
    backgroundColor: BioLensColors.emeraldDeep,
  ),
  AvatarPreset(
    key: 'preset_athlete',
    label: 'Runner',
    icon: Icons.directions_run_rounded,
    backgroundColor: BioLensColors.info,
  ),
  AvatarPreset(
    key: 'preset_vitality',
    label: 'Heart Care',
    icon: Icons.favorite_rounded,
    backgroundColor: BioLensColors.danger,
  ),
  AvatarPreset(
    key: 'preset_calm',
    label: 'Zen / Mind',
    icon: Icons.self_improvement_rounded,
    backgroundColor: BioLensColors.purpleAccent,
  ),
  AvatarPreset(
    key: 'preset_smile',
    label: 'Joy',
    icon: Icons.sentiment_very_satisfied_rounded,
    backgroundColor: BioLensColors.orangeAccent,
  ),
];

class BioLensAvatar extends StatelessWidget {
  final UserProfileModel user;
  final double size;
  final bool showBadge;
  final VoidCallback? onTap;

  const BioLensAvatar({
    super.key,
    required this.user,
    this.size = 44,
    this.showBadge = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Widget avatarContent = _buildContent();

    Widget avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: BioLensColors.primary,
        border: Border.all(color: Colors.white, width: size > 60 ? 3 : 2),
        boxShadow: [
          BoxShadow(
            color: BioLensColors.primary.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(child: avatarContent),
    );

    if (showBadge) {
      avatar = Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.28,
              height: size * 0.28,
              decoration: BoxDecoration(
                color: BioLensColors.success,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
        ],
      );
    }

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(size),
        child: avatar,
      );
    }

    return avatar;
  }

  Widget _buildContent() {
    final image = user.profileImage;

    if (image != null && image.isNotEmpty) {
      // 1. Check if it's one of the presets
      final preset = kAvatarPresets.where((p) => p.key == image).firstOrNull;
      if (preset != null) {
        return Container(
          color: preset.backgroundColor,
          child: Center(
            child: Icon(preset.icon, color: Colors.white, size: size * 0.52),
          ),
        );
      }

      // 2. Check if it's a network image URL
      if (image.startsWith('http://') || image.startsWith('https://')) {
        return Image.network(
          image,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildInitials(),
        );
      }

      // 3. Check if it's an asset
      if (image.startsWith('assets/')) {
        return Image.asset(
          image,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildInitials(),
        );
      }
    }

    // Default: initials
    return _buildInitials();
  }

  Widget _buildInitials() {
    return Container(
      color: BioLensColors.primary,
      child: Center(
        child: Text(
          user.initials,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: size * 0.38,
            letterSpacing: -0.5,
          ),
        ),
      ),
    );
  }
}
