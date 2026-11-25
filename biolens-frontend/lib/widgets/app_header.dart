import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/biolens_theme.dart';
import '../models/biolens_models.dart';
import 'avatar_widget.dart';

class AppHeaderWidget extends StatelessWidget {
  final BioLensAppState appState;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenSupport;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenProfile;

  const AppHeaderWidget({
    super.key,
    required this.appState,
    required this.onOpenNotifications,
    required this.onOpenSupport,
    required this.onOpenSettings,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 1. Switched Caregiver Context Sticky Banner (If managing another profile)
        if (appState.isSwitchedMode) _buildSwitchedBanner(context),

        // 2. Main Header Greeting & Utility Icons
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // User Profile Avatar & Greeting
              Expanded(
                child: Row(
                  children: [
                    // Circular Profile Picture Window
                    BioLensAvatar(
                      user: appState.currentUser,
                      size: 46,
                      showBadge: true,
                      onTap: onOpenProfile,
                    ),
                    const SizedBox(width: 12),

                    // Greeting Column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appState.isSwitchedMode
                                ? "Viewing ${appState.switchedProfile!.name.split(' ').first}'s Profile"
                                : "Hello, ${appState.currentUser.fullName.split(' ').first}",
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: BioLensColors.textPrimary,
                              letterSpacing: -0.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            "Take care of your health, it's the real wealth.",
                            style: TextStyle(
                              fontSize: 11.5,
                              color: BioLensColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Utility Icons: Notifications, Support, Settings
              Row(
                children: [
                  _buildIconButton(
                    icon: Icons.notifications_none_rounded,
                    hasBadge: true,
                    onTap: onOpenNotifications,
                  ),
                  const SizedBox(width: 8),
                  _buildIconButton(
                    icon: Icons.headset_mic_outlined,
                    onTap: onOpenSupport,
                  ),
                  const SizedBox(width: 8),
                  _buildIconButton(
                    icon: Icons.settings_outlined,
                    onTap: onOpenSettings,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchedBanner(BuildContext context) {
    final profile = appState.switchedProfile!;
    Color bannerBg;
    String prefixIcon;
    String label;

    switch (profile.role) {
      case AccessRole.viewOnly:
        bannerBg = BioLensColors.caregiverBannerBg;
        prefixIcon = "👁️";
        label = "Viewing: ${profile.name} (View-Only)";
        break;
      case AccessRole.dependent:
        bannerBg = const Color(0xFF0F766E);
        prefixIcon = "🛡️";
        label = "Dependent: ${profile.name}";
        break;
      case AccessRole.privileged:
      default:
        bannerBg = const Color(0xFF2563EB);
        prefixIcon = "⚙️";
        label = "Managing: ${profile.name} (Privileged)";
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      decoration: BoxDecoration(
        color: bannerBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: bannerBg.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(prefixIcon, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          InkWell(
            onTap: () => appState.switchBackToSelf(),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                "Switch Back",
                style: TextStyle(
                  color: BioLensColors.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    bool hasBadge = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: BioLensColors.border),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: 20, color: BioLensColors.textPrimary),
            if (hasBadge)
              Positioned(
                top: 8,
                right: 9,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: BioLensColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
