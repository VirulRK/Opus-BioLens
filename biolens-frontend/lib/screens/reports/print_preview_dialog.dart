import 'package:flutter/material.dart';

import '../../models/biolens_models.dart';
import '../../theme/biolens_theme.dart';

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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Printable AI Report Preview",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: BioLensColors.textPrimary,
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: BioLensColors.mintBackground,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 18,
                      color: BioLensColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Document Box
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: BioLensColors.primary, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Green Header Pill
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 10,
                    ),
                    decoration: BoxDecoration(
                      color: BioLensColors.primaryDark,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      "AI-GENERATED SUPPLEMENTARY INFORMATION —\nNOT AN OFFICIAL LAB REPORT",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Metadata 2x2 grid
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Patient: Randinu Perera",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "Test Date: 14 Oct 2026",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Source Lab: ${report.labName}",
                        style: const TextStyle(
                          fontSize: 11,
                          color: BioLensColors.textSecondary,
                        ),
                      ),
                      const Text(
                        "Generated: 19 Oct 2026",
                        style: TextStyle(
                          fontSize: 11,
                          color: BioLensColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: BioLensColors.border, height: 20),

                  // 1. Plain-Language AI Summary
                  const Text(
                    "1. Plain-Language AI Summary",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "• Fasting Blood Glucose (115 mg/dL) and LDL Cholesterol (142 mg/dL) are moderately above the reference range.",
                    style: TextStyle(
                      fontSize: 11,
                      color: BioLensColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "• Longitudinal 4-report trend shows gradual upward movement in fasting glucose.",
                    style: TextStyle(
                      fontSize: 11,
                      color: BioLensColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Mandatory Disclaimer Card in Amber
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: BioLensColors.attentionLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: BioLensColors.warning.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Text(
                      "Mandatory Disclaimer: Generated by BioLens AI for educational purposes only. Always consult a qualified physician for diagnosis.",
                      style: TextStyle(
                        fontSize: 10.5,
                        color: BioLensColors.attention,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Print / Download CTA Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        "PDF Supplementary AI Report exported to downloads.",
                      ),
                      backgroundColor: BioLensColors.primaryDark,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const Text(
                  "Download / Print Supplementary PDF",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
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
