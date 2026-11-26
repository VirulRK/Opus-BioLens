import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class PrintPreviewDialog extends StatelessWidget {
  final LabReportModel report;

  const PrintPreviewDialog({super.key, required this.report});

  static void show(BuildContext context, LabReportModel report) {
    showDialog(
      context: context,
      builder: (context) => PrintPreviewDialog(report: report),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    "Printable Report Preview",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: BioLensColors.forest,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: BioLensColors.scaffoldBackground,
                      shape: BoxShape.circle,
                      border: Border.all(color: BioLensColors.border),
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 20,
                      color: BioLensColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Document Box
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: BioLensColors.forest.withValues(alpha: 0.3),
                  width: 1.5,
                ),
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
                  // Green Header Pill
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 14,
                    ),
                    decoration: BoxDecoration(
                      color: BioLensColors.forest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      "AI-GENERATED SUPPLEMENTARY INFORMATION\nNOT AN OFFICIAL LAB REPORT",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.6,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Metadata 2x2 grid
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Patient: Randinu Perera",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                      Text(
                        "Test Date: 14 Oct 2026",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Source Lab: ${report.labName}",
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: BioLensColors.textSecondary,
                        ),
                      ),
                      const Text(
                        "Generated: 19 Oct 2026",
                        style: TextStyle(
                          fontSize: 13.5,
                          color: BioLensColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: BioLensColors.border, height: 24),

                  // 1. Plain-Language AI Summary
                  const Text(
                    "Plain-Language Summary",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "• Fasting Blood Glucose (115 mg/dL) and LDL Cholesterol (142 mg/dL) are moderately above the normal reference range.",
                    style: TextStyle(
                      fontSize: 14,
                      color: BioLensColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "• Longitudinal 4-report trend shows gradual upward movement in fasting glucose over the past 12 months.",
                    style: TextStyle(
                      fontSize: 14,
                      color: BioLensColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Mandatory Disclaimer Card in Amber
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: BioLensColors.attentionLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: BioLensColors.attention.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("⚠️", style: TextStyle(fontSize: 16)),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Mandatory Disclaimer: Generated by BioLens AI for educational purposes only. Always consult a qualified physician for clinical diagnosis.",
                            style: TextStyle(
                              fontSize: 13,
                              color: BioLensColors.attention,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Print / Download CTA Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        "PDF Supplementary AI Report exported to downloads.",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: BioLensColors.forest,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.print_outlined, size: 20),
                label: const Text(
                  "Download / Print Supplementary PDF",
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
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
