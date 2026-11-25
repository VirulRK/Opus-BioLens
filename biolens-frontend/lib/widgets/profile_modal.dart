import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/biolens_theme.dart';
import 'avatar_widget.dart';

class ProfileDetailModalSheet extends StatefulWidget {
  final BioLensAppState appState;

  const ProfileDetailModalSheet({super.key, required this.appState});

  static void show(BuildContext context, BioLensAppState appState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ProfileDetailModalSheet(appState: appState),
    );
  }

  @override
  State<ProfileDetailModalSheet> createState() =>
      _ProfileDetailModalSheetState();
}

class _ProfileDetailModalSheetState extends State<ProfileDetailModalSheet> {
  void _openAvatarPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (pickerCtx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: BioLensColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Choose Profile Avatar",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: BioLensColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ...kAvatarPresets.map((preset) {
                  final isSelected =
                      widget.appState.currentUser.profileImage == preset.key;
                  return InkWell(
                    onTap: () {
                      widget.appState.updateProfileImage(preset.key);
                      setState(() {});
                      Navigator.pop(pickerCtx);
                    },
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? BioLensColors.primary
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: preset.backgroundColor,
                        ),
                        child: Icon(preset.icon, color: Colors.white, size: 24),
                      ),
                    ),
                  );
                }),
                // Reset to initials
                InkWell(
                  onTap: () {
                    widget.appState.updateProfileImage(null);
                    setState(() {});
                    Navigator.pop(pickerCtx);
                  },
                  borderRadius: BorderRadius.circular(30),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: BioLensColors.mintBackground,
                      border: Border.all(color: BioLensColors.border),
                    ),
                    child: const Center(
                      child: Text(
                        "Initials",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.appState.currentUser;
    final state = widget.appState;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: BioLensColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.account_circle_outlined,
                    color: BioLensColors.primaryDark,
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Text(
                    "Profile Details",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(
                  Icons.close,
                  size: 20,
                  color: BioLensColors.textMuted,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Scrollable Body
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  // Profile Avatar Hero
                  Center(
                    child: Stack(
                      children: [
                        BioLensAvatar(user: user, size: 80, showBadge: true),
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: InkWell(
                            onTap: _openAvatarPicker,
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: BioLensColors.primaryDark,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt_outlined,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Name & Username
                  Text(
                    user.fullName,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    "@${user.username} • ${user.email}",
                    style: const TextStyle(
                      fontSize: 12,
                      color: BioLensColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Verified Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: BioLensColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified,
                          size: 14,
                          color: BioLensColors.primary,
                        ),
                        SizedBox(width: 5),
                        Text(
                          "Primary Health Profile • Sri Lanka PDPA Verified",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: BioLensColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Biometrics & Demographics Cards Grid
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricTile(
                          icon: Icons.cake_outlined,
                          label: "Age",
                          value: "${user.age} yrs",
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMetricTile(
                          icon: Icons.person_outline,
                          label: "Gender",
                          value: user.gender,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMetricTile(
                          icon: Icons.monitor_weight_outlined,
                          label: "Weight",
                          value: "${user.weight} kg",
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Health Insights & Status Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: BioLensColors.mintBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: BioLensColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.track_changes_rounded,
                              size: 16,
                              color: BioLensColors.primaryDark,
                            ),
                            SizedBox(width: 6),
                            Text(
                              "Health Target & Tracking",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: BioLensColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _buildHealthSummaryRow(
                          "Primary Goal",
                          "${state.goal.biomarkerName} (${state.goal.targetValue.toInt()} ${state.goal.unit})",
                        ),
                        const SizedBox(height: 6),
                        _buildHealthSummaryRow(
                          "Lab Reports Analyzed",
                          "${state.reports.length} Total Reports",
                        ),
                        const SizedBox(height: 6),
                        _buildHealthSummaryRow(
                          "Doctor Passes Active",
                          "${state.doctorPasses.where((p) => !p.isRevoked).length} Active QR Pass",
                        ),
                        const SizedBox(height: 6),
                        _buildHealthSummaryRow(
                          "Connected Family Members",
                          "${state.familyProfiles.length} Profiles Linked",
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Action: Change Avatar
                  OutlinedButton.icon(
                    onPressed: _openAvatarPicker,
                    icon: const Icon(Icons.photo_library_outlined, size: 16),
                    label: const Text("Change Profile Avatar"),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BioLensColors.primary,
                      side: const BorderSide(color: BioLensColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: BioLensColors.mintBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BioLensColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: BioLensColors.primary),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: BioLensColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: BioLensColors.textPrimary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildHealthSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: BioLensColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: BioLensColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
