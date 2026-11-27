import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/session_state.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class SwitchedViewOnlyWidget extends StatelessWidget {
  final SessionState sessionState;

  const SwitchedViewOnlyWidget({super.key, required this.sessionState});

  @override
  Widget build(BuildContext context) {
    final profile = sessionState.switchedProfile!;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: BioLensColors.border, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: BioLensColors.attentionLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                "ACTIVE CAREGIVER SESSION • VIEW-ONLY SCOPE",
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: BioLensColors.attention,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Profile Title
            Text(
              profile.name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: BioLensColors.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 18),

            // Permissions Checklist Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: BioLensColors.scaffoldBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: BioLensColors.border),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text("✅", style: TextStyle(fontSize: 16)),
                      SizedBox(width: 10),
                      Text(
                        "Allowed in View-Only Mode:",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.forest,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: EdgeInsets.only(left: 26),
                    child: Text(
                      "• View Dashboard Stats, Lab Reports, AI Summaries & Biomarker Trends.",
                      style: TextStyle(
                        fontSize: 14,
                        color: BioLensColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  SizedBox(height: 16),

                  Row(
                    children: [
                      Text("🔒", style: TextStyle(fontSize: 16)),
                      SizedBox(width: 10),
                      Text(
                        "Restricted in View-Only Mode:",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.attention,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: EdgeInsets.only(left: 26),
                    child: Text(
                      "• Uploading reports, modifying goals, prompting AI Chat, and generating Doctor QR passes are locked.",
                      style: TextStyle(
                        fontSize: 14,
                        color: BioLensColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  SizedBox(height: 16),

                  Row(
                    children: [
                      Text("🛡️", style: TextStyle(fontSize: 16)),
                      SizedBox(width: 10),
                      Text(
                        "Identity Protection Rule:",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.danger,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: EdgeInsets.only(left: 26),
                    child: Text(
                      "• Personal credentials (Name, Email, Security settings) are strictly confidential and read-only.",
                      style: TextStyle(
                        fontSize: 14,
                        color: BioLensColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Upgrade Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        "Upgrade request sent to ${profile.name}!",
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: BioLensColors.forest,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                label: Text(
                  "Request Full Access from ${profile.name.split(' ').first}",
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: BioLensColors.forest,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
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
