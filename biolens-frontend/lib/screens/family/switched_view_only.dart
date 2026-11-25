import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../../theme/biolens_theme.dart';

class SwitchedViewOnlyWidget extends StatelessWidget {
  final BioLensAppState appState;

  const SwitchedViewOnlyWidget({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final profile = appState.switchedProfile!;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFF38BDF8),
            width: 2,
          ), // Blue outline in 14.png
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: BioLensColors.attentionLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                "ACTIVE CAREGIVER SESSION • VIEW-ONLY SCOPE",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: BioLensColors.attention,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Profile Title
            Text(
              profile.name,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: BioLensColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),

            // Permissions Checklist Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: BioLensColors.mintBackground,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text("✅", style: TextStyle(fontSize: 14)),
                      SizedBox(width: 8),
                      Text(
                        "Allowed in View-Only Mode:",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Padding(
                    padding: EdgeInsets.only(left: 24),
                    child: Text(
                      "• View Dashboard Stats, Lab Reports, AI Summaries & Biomarker Trends.",
                      style: TextStyle(
                        fontSize: 12,
                        color: BioLensColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ),
                  SizedBox(height: 14),

                  Row(
                    children: [
                      Text("🔒", style: TextStyle(fontSize: 14)),
                      SizedBox(width: 8),
                      Text(
                        "Restricted in View-Only Mode:",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.attention,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Padding(
                    padding: EdgeInsets.only(left: 24),
                    child: Text(
                      "• Uploading reports, setting goals, prompting AI Chat, and generating Doctor QR codes are locked.",
                      style: TextStyle(
                        fontSize: 12,
                        color: BioLensColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ),
                  SizedBox(height: 14),

                  Row(
                    children: [
                      Text("🛡️", style: TextStyle(fontSize: 14)),
                      SizedBox(width: 8),
                      Text(
                        "Identity Protection Rule:",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.danger,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Padding(
                    padding: EdgeInsets.only(left: 24),
                    child: Text(
                      "• Personal credentials (Name, Email, Password) are strictly read-only.",
                      style: TextStyle(
                        fontSize: 12,
                        color: BioLensColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Upgrade Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Upgrade request sent to ${profile.name}!"),
                      backgroundColor: BioLensColors.primaryDark,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                label: Text(
                  "Request Privileged Access from ${profile.name.split(' ').first}",
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: BioLensColors.primaryDark,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
