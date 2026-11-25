import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/widgets/avatar_widget.dart';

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

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Good morning,";
    if (hour < 17) return "Good afternoon,";
    return "Good evening,";
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Switched Caregiver Context Banner
        if (appState.session.isSwitchedMode) _buildSwitchedBanner(context),

        // Main Header: Avatar + Greeting + Icons (Matching Reference UI)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // User Profile Avatar & Greeting
              Expanded(
                child: Row(
                  children: [
                    BioLensAvatar(
                      user: appState.session.currentUser,
                      size: 50,
                      showBadge: true,
                      onTap: onOpenProfile,
                    ),
                    const SizedBox(width: 14),

                    // Greeting Column (Thick header typography matching other screen titles)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appState.session.isSwitchedMode
                                ? "Managing Profile"
                                : _getGreeting(),
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: BioLensColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            appState.session.isSwitchedMode
                                ? appState.session.switchedProfile!.name
                                : appState.session.currentUser.fullName,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: BioLensColors.forest,
                              letterSpacing: -0.6,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Utility Icons: Support Tickets (to left of notification), Notifications & Settings
              Row(
                children: [
                  _buildIconButton(
                    icon: Icons.headset_mic_outlined,
                    onTap: onOpenSupport,
                  ),
                  const SizedBox(width: 8),
                  _buildIconButton(
                    icon: Icons.notifications_none_rounded,
                    hasBadge: appState.notificationState.hasUnreadNotifications,
                    onTap: onOpenNotifications,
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
    final profile = appState.session.switchedProfile!;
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
        bannerBg = BioLensColors.forest;
        prefixIcon = "🛡️";
        label = "Dependent: ${profile.name}";
        break;
      case AccessRole.privileged:
      default:
        bannerBg = BioLensColors.indigoDark;
        prefixIcon = "⚙️";
        label = "Managing: ${profile.name} (Privileged)";
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 6),
      decoration: BoxDecoration(
        color: bannerBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: bannerBg.withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(prefixIcon, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          InkWell(
            onTap: () => appState.session.switchBackToSelf(),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                "Switch Back",
                style: TextStyle(
                  color: BioLensColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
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
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: BioLensColors.border, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: 22, color: BioLensColors.textPrimary),
            if (hasBadge)
              Positioned(
                top: 10,
                right: 11,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: BioLensColors.forest,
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
