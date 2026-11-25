import 'package:flutter/material.dart';

import '../../theme/biolens_theme.dart';
import '../../widgets/trend_line_chart.dart';

class DoctorViewScreen extends StatelessWidget {
  const DoctorViewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BioLensColors.mintBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Top Green Banner (Matching 12.png)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: const BoxDecoration(color: BioLensColors.primaryDark),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "EXTERNAL DOCTOR READ-ONLY PORTAL (NO LOGIN REQUIRED)",
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFC7EDE0),
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          "Patient: Randinu Perera • Verified Lab Records",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Text(
                        "Close",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Notice: Unbiased Clinical View
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD6F5E7),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: BioLensColors.primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 11.5,
                            color: BioLensColors.textSecondary,
                            height: 1.35,
                          ),
                          children: [
                            TextSpan(
                              text: "Unbiased Clinical View: ",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: BioLensColors.primaryDark,
                              ),
                            ),
                            TextSpan(
                              text: "Only verified laboratory measurements, reference ranges, and original source PDFs are displayed here. AI summaries are excluded so clinical judgment remains uninfluenced.",
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Section 1: Official Extracted Biomarkers Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: BioLensColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  "1. Official Extracted Biomarkers (Asiri Health Laboratories)",
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: BioLensColors.textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: BioLensColors.mintBackground,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  "14 Oct 2026",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: BioLensColors.primaryDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(
                            color: BioLensColors.borderLight,
                            height: 20,
                          ),

                          _buildDoctorBiomarkerRow(
                            "Fasting Blood Glucose",
                            "115 mg/dL",
                            "(Ref: 70–99)",
                            isWarning: true,
                          ),
                          _buildDoctorBiomarkerRow(
                            "LDL Cholesterol",
                            "142 mg/dL",
                            "(Ref: 0–129)",
                            isWarning: true,
                          ),
                          _buildDoctorBiomarkerRow(
                            "HDL Cholesterol",
                            "52 mg/dL",
                            "(Ref: 40–90)",
                          ),
                          _buildDoctorBiomarkerRow(
                            "Triglycerides",
                            "128 mg/dL",
                            "(Ref: 40–149)",
                          ),
                          _buildDoctorBiomarkerRow(
                            "Hemoglobin (Hb)",
                            "14.8 g/dL",
                            "(Ref: 13.5–17.5)",
                          ),
                          _buildDoctorBiomarkerRow(
                            "25-OH Vitamin D (First Baseline Test)",
                            "34 ng/mL",
                            "(Ref: 30–100)",
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Section 2: Longitudinal Biomarker Trend
                    const Text(
                      "2. Longitudinal Biomarker Trend (Fasting Blood Glucose)",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const TrendLineChartWidget(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDoctorBiomarkerRow(
    String name,
    String value,
    String ref, {
    bool isWarning = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: BioLensColors.textPrimary,
              ),
            ),
          ),
          RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 12),
              children: [
                TextSpan(
                  text: "$value ",
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: isWarning
                        ? BioLensColors.warning
                        : BioLensColors.primaryDark,
                  ),
                ),
                TextSpan(
                  text: ref,
                  style: const TextStyle(color: BioLensColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
