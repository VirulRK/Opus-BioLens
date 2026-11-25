import 'package:flutter/material.dart';

import '../../models/biolens_models.dart';
import '../../state/app_state.dart';
import '../../theme/biolens_theme.dart';
import 'switched_view_only.dart';
import 'switched_dependent.dart';

class FamilyTab extends StatelessWidget {
  final BioLensAppState appState;

  const FamilyTab({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    // If switched into another person's profile, render the specific Caregiver Session View
    if (appState.isSwitchedMode) {
      if (appState.isViewOnlyMode) {
        return SwitchedViewOnlyWidget(appState: appState);
      } else if (appState.isDependentMode) {
        return SwitchedDependentWidget(appState: appState);
      } else {
        // Privileged Mode
        return _buildPrivilegedSessionView(context);
      }
    }

    // Default Own Account View (Matching 13.png)
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section 1: Profiles I Manage
          const Text(
            "1. Profiles I Manage (Caregiver Access)",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: BioLensColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),

          ...appState.familyProfiles.map(
            (profile) => _buildProfileCard(context, profile),
          ),
          const SizedBox(height: 8),

          // Two Action Buttons: + Request Access | + Add Dependent
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _showRequestAccessModal(context),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text(
                    "Request Access",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BioLensColors.primaryDark,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showAddDependentModal(context),
                  icon: const Icon(
                    Icons.person_add_alt,
                    size: 16,
                    color: BioLensColors.primaryDark,
                  ),
                  label: const Text(
                    "Add Dependent",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: BioLensColors.primaryDark,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: BioLensColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Section 2: Pending Requests
          if (appState.pendingRequest != null) ...[
            const Text(
              "2. Pending Requests (Incoming & Outgoing)",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: BioLensColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: BioLensColors.attentionLight,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: BioLensColors.warning.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text("📩", style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 13,
                              color: BioLensColors.textPrimary,
                            ),
                            children: [
                              TextSpan(
                                text: appState.pendingRequest!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const TextSpan(text: " requested "),
                              const TextSpan(
                                text: "Privileged Access",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: BioLensColors.primaryDark,
                                ),
                              ),
                              const TextSpan(text: " to your profile."),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          appState.approvePendingRequest();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Request approved! Nimal Perera added to profiles.",
                              ),
                              backgroundColor: BioLensColors.primaryDark,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: BioLensColors.primaryDark,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          "Approve",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: () {
                          appState.denyPendingRequest();
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          side: const BorderSide(color: BioLensColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          "Deny",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: BioLensColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Section 3: Who Can Access My Account
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "3. Who Can Access My Account",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: BioLensColors.textPrimary,
                ),
              ),
              InkWell(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Family invitation link generated!"),
                      backgroundColor: BioLensColors.primaryDark,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: BioLensColors.primaryLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    "+ Invite Member",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: BioLensColors.primaryDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: BioLensColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Kamala Perera (Mother)",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "👁️ View-Only",
                      style: TextStyle(
                        fontSize: 11,
                        color: BioLensColors.textMuted,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Access revoked for Kamala Perera."),
                        backgroundColor: BioLensColors.danger,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: const Text(
                    "Revoke",
                    style: TextStyle(
                      color: BioLensColors.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, FamilyProfileModel profile) {
    String badgeText;
    Color badgeColor;
    Color badgeBg;

    switch (profile.role) {
      case AccessRole.privileged:
        badgeText = "⚙️ Privileged Access";
        badgeColor = BioLensColors.primaryDark;
        badgeBg = BioLensColors.primaryLight;
        break;
      case AccessRole.viewOnly:
        badgeText = "👁️ View-Only Access";
        badgeColor = BioLensColors.attention;
        badgeBg = BioLensColors.attentionLight;
        break;
      case AccessRole.dependent:
        badgeText = "🛡️ Dependent Sub-Profile";
        badgeColor = const Color(0xFF0F766E);
        badgeBg = const Color(0xFFCCFBF1);
        break;
      case AccessRole.self:
        badgeText = "Self";
        badgeColor = BioLensColors.textPrimary;
        badgeBg = Colors.white;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BioLensColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: BioLensColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              appState.switchProfile(profile);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.primaryDark,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Row(
              children: [
                Text(
                  "Switch",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                SizedBox(width: 4),
                Icon(Icons.arrow_forward_rounded, size: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivilegedSessionView(BuildContext context) {
    final profile = appState.switchedProfile!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: BioLensColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Managing: ${profile.name} (Privileged)",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            const Text(
              "You have full authorized access to upload reports, set goals, and consult AI Chat on behalf of this family member.",
              style: TextStyle(
                fontSize: 12,
                color: BioLensColors.textSecondary,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => appState.switchBackToSelf(),
              style: ElevatedButton.styleFrom(
                backgroundColor: BioLensColors.primaryDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text("Switch Back to My Account"),
            ),
          ],
        ),
      ),
    );
  }

  void _showRequestAccessModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Request Access to Family Member",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const TextField(
              decoration: InputDecoration(
                labelText: "Relative's Email or Phone Number",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Access request sent to relative!"),
                      backgroundColor: BioLensColors.primaryDark,
                    ),
                  );
                },
                child: const Text("Send Request"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDependentModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Add Dependent Sub-Profile",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              "For a child or elderly relative without a smartphone or email.",
              style: TextStyle(fontSize: 12, color: BioLensColors.textMuted),
            ),
            const SizedBox(height: 12),
            const TextField(
              decoration: InputDecoration(
                labelText: "Full Name",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            const TextField(
              decoration: InputDecoration(
                labelText: "Relationship (e.g., Grandmother, Son)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Dependent sub-profile created!"),
                      backgroundColor: BioLensColors.primaryDark,
                    ),
                  );
                },
                child: const Text("Create Dependent Profile"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
