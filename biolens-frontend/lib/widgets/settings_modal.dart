import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/biolens_theme.dart';
import '../screens/login_screen.dart';
import 'avatar_widget.dart';

class SettingsModalSheet extends StatelessWidget {
  final BioLensAppState appState;

  const SettingsModalSheet({super.key, required this.appState});

  static void show(BuildContext context, BioLensAppState appState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SettingsModalSheet(appState: appState),
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: BioLensColors.primary,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      "Privacy Policy",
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
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoSection(
                      icon: Icons.gavel_rounded,
                      title: "1. Sri Lanka PDPA Compliance",
                      description: "BioLens complies with the Sri Lanka Personal Data Protection Act (PDPA) No. 9 of 2022. Your personal identifiable information is securely stored, never sold, and processed strictly for health timeline analysis.",
                    ),
                    const SizedBox(height: 16),
                    _buildInfoSection(
                      icon: Icons.auto_fix_high_rounded,
                      title: "2. Automatic AI Anonymization (sanitizePII)",
                      description: "Prior to sending optical character recognition (OCR) text to AI models for medical summarization, all sensitive data—including full patient names, National Identity Card (NIC) numbers, addresses, and phone numbers—are automatically detected and stripped.",
                    ),
                    const SizedBox(height: 16),
                    _buildInfoSection(
                      icon: Icons.lock_outline_rounded,
                      title: "3. End-to-End Data Security",
                      description: "All uploaded biometric reports, trends, and laboratory parameters are stored with AES-256 bit encryption at rest and TLS 1.3 encryption in transit.",
                    ),
                    const SizedBox(height: 16),
                    _buildInfoSection(
                      icon: Icons.key_rounded,
                      title: "4. Doctor Sharing & Access Controls",
                      description: "External physicians can only access specified reports when you generate an explicit time-limited QR/PIN pass. Doctor access logs are auditable, and permissions can be revoked at any second from your dashboard.",
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTermsAndConditions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      color: BioLensColors.primary,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      "Terms & Conditions",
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
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoSection(
                      icon: Icons.health_and_safety_outlined,
                      title: "1. Medical Informational Disclaimer",
                      description: "BioLens provides digital health timeline visualization, laboratory trend tracking, and artificial intelligence-assisted educational explanations. BioLens does NOT replace professional medical diagnosis, clinical treatment plans, or emergency healthcare services. Always consult a qualified medical physician regarding lab test interpretations.",
                    ),
                    const SizedBox(height: 16),
                    _buildInfoSection(
                      icon: Icons.folder_shared_outlined,
                      title: "2. Health Records Ownership",
                      description: "You retain full ownership of all lab reports uploaded to BioLens. You may export, share, or delete your health records and associated biomarker histories at any time.",
                    ),
                    const SizedBox(height: 16),
                    _buildInfoSection(
                      icon: Icons.supervisor_account_outlined,
                      title: "3. Family & Dependent Delegation",
                      description: "By granting family members 'Privileged' or 'View-Only' roles, you consent to their ability to view or upload lab records on behalf of your profile as specified in the Family Tab.",
                    ),
                    const SizedBox(height: 16),
                    _buildInfoSection(
                      icon: Icons.verified_user_outlined,
                      title: "4. User Responsibilities",
                      description: "Users are responsible for ensuring that uploaded laboratory documents are legitimate and that credentials used to access the application remain confidential.",
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: BioLensColors.danger),
            SizedBox(width: 8),
            Text(
              "Log Out",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: const Text(
          "Are you sure you want to log out of your BioLens account? You will need to log back in to access your health data.",
          style: TextStyle(
            fontSize: 13,
            color: BioLensColors.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text(
              "Cancel",
              style: TextStyle(
                color: BioLensColors.textSecondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              // 1. Close dialog
              Navigator.pop(dialogCtx);
              // 2. Close bottom sheet
              Navigator.pop(context);

              // 3. Reset app session
              appState.logout();

              // 4. Navigate back to LoginScreen
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (context) => LoginScreen(appState: appState),
                ),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.danger,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              "Log Out",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initials = appState.userName
        .trim()
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
        .take(2)
        .join();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
                    Icons.settings_outlined,
                    color: BioLensColors.primaryDark,
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Text(
                    "Settings & Account",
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

          // 1. User Profile Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: BioLensColors.mintBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: BioLensColors.border),
            ),
            child: Row(
              children: [
                // Avatar
                BioLensAvatar(
                  user: appState.currentUser,
                  size: 50,
                  showBadge: true,
                ),
                const SizedBox(width: 14),
                // Name & Email
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              appState.userName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: BioLensColors.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: BioLensColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              "Owner",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: BioLensColors.primaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        appState.userEmail,
                        style: const TextStyle(
                          fontSize: 12,
                          color: BioLensColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Row(
                        children: [
                          Icon(
                            Icons.verified,
                            size: 13,
                            color: BioLensColors.primary,
                          ),
                          SizedBox(width: 4),
                          Text(
                            "Sri Lanka PDPA Verified Account",
                            style: TextStyle(
                              fontSize: 11,
                              color: BioLensColors.primaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Privacy Policy Tile
          _buildSettingsTile(
            context: context,
            icon: Icons.shield_outlined,
            iconColor: BioLensColors.primary,
            title: "Privacy & Policy",
            subtitle: "Data protection, AI anonymization & security",
            onTap: () => _showPrivacyPolicy(context),
          ),
          const SizedBox(height: 10),

          // 3. Terms & Conditions Tile
          _buildSettingsTile(
            context: context,
            icon: Icons.description_outlined,
            iconColor: BioLensColors.primaryDark,
            title: "Terms & Conditions",
            subtitle: "Medical disclaimer, usage terms & consent",
            onTap: () => _showTermsAndConditions(context),
          ),
          const SizedBox(height: 18),

          // 4. Log Out Button
          InkWell(
            onTap: () => _confirmLogout(context),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: BioLensColors.dangerLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: BioLensColors.danger.withValues(alpha: 0.3),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.logout_rounded,
                    color: BioLensColors.danger,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    "Log Out",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: BioLensColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // App Version
          const Center(
            child: Text(
              "BioLens v1.0.0 • Longitudinal Biometric Platform",
              style: TextStyle(fontSize: 11, color: BioLensColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required BuildContext context,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: BioLensColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: BioLensColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: BioLensColors.textMuted,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildInfoSection({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BioLensColors.mintBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BioLensColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: BioLensColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: BioLensColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: BioLensColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: BioLensColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
