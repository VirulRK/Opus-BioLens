import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/ambient_glow_background.dart';

class OnboardingScreen extends StatelessWidget {
  final VoidCallback onContinue;

  const OnboardingScreen({super.key, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BioLensColors.mintBackground,
      body: AmbientGlowBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 16.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Top Brand & Skip
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "BIOLENS",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                        color: BioLensColors.forest,
                      ),
                    ),
                    InkWell(
                      onTap: onContinue,
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BioLensShapes.decoration(
                          color: Colors.white,
                          radius: 24,
                          borderColor: BioLensColors.border,
                          borderWidth: 1,
                          shadows: BioLensShapes.subtleGreenHalo,
                        ),
                        child: const Row(
                          children: [
                            Text(
                              "Skip",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: BioLensColors.textSecondary,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: BioLensColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Scrollable middle content (keeps CTA pinned on-screen)
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Central Floating Document Icon
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: BioLensColors.mint,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: BioLensColors.forest.withValues(
                                  alpha: 0.08,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.description_outlined,
                            size: 34,
                            color: BioLensColors.forest,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Main Heading
                        const Text(
                          "Your health information,\norganized in one place.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: BioLensColors.textPrimary,
                            height: 1.25,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: BioLensColors.mint,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Text(
                            "Receive  →  Understand  →  Track  →  Share",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: BioLensColors.forest,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 4 Value Pillars List
                        _buildPillarCard(
                          stepNumber: "1",
                          title: "Keep your reports together",
                          description: "Consolidate scattered PDFs, paper photos, and direct digital lab deliveries.",
                        ),
                        _buildPillarCard(
                          stepNumber: "2",
                          title: "Understand your results safely",
                          description: "Automatic PII anonymization protects your identity before plain-language AI analysis.",
                        ),
                        _buildPillarCard(
                          stepNumber: "3",
                          title: "Track your health over time",
                          description: "Plot multi-report biomarker trends against lab reference ranges and personal goals.",
                        ),
                        _buildPillarCard(
                          stepNumber: "4",
                          title: "Share unbiased lab records",
                          description: "Generate expiring QR passes for doctors and manage dependent or elderly profiles.",
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Page Indicator Dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 28,
                      height: 6,
                      decoration: BoxDecoration(
                        color: BioLensColors.forest,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildDot(BioLensColors.emerald.withValues(alpha: 0.3)),
                    const SizedBox(width: 8),
                    _buildDot(BioLensColors.emerald.withValues(alpha: 0.2)),
                    const SizedBox(width: 8),
                    _buildDot(BioLensColors.emerald.withValues(alpha: 0.15)),
                  ],
                ),
                const SizedBox(height: 14),

                // CTA Button
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: onContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BioLensColors.forest,
                      elevation: 3,
                      shadowColor: BioLensColors.forest.withValues(alpha: 0.35),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Go to my dashboard",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 10),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Footer
                const Text(
                  "Compliant with Sri Lanka PDPA • Privacy & Terms",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: BioLensColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPillarCard({
    required String stepNumber,
    required String title,
    required String description,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BioLensShapes.decoration(
        color: Colors.white,
        radius: 22,
        borderColor: BioLensColors.border,
        borderWidth: 1.2,
        shadows: BioLensShapes.subtleGreenHalo,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: BioLensColors.mint,
              shape: BoxShape.circle,
            ),
            child: Text(
              stepNumber,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: BioLensColors.forest,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: BioLensColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 14,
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

  Widget _buildDot(Color color) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
