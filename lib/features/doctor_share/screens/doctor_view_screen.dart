import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/biomarker_range_bar.dart';
import 'package:biolens/core/widgets/ambient_glow_background.dart';

class DoctorViewScreen extends StatelessWidget {
  final List<LabReportModel>? reports;
  final String sessionTitle;

  const DoctorViewScreen({
    super.key,
    this.reports,
    this.sessionTitle = "Session 1",
  });

  @override
  Widget build(BuildContext context) {
    // Default sample reports if none passed
    final displayReports = reports != null && reports!.isNotEmpty
        ? reports!
        : [
            LabReportModel(
              id: "REP-01",
              title: "Comprehensive Metabolic & Lipid Panel",
              labName: "Asiri Health Laboratories",
              date: "26 OCT 2026",
              source: "Lab Delivered",
              abnormalCount: 2,
              totalBiomarkers: 6,
              aiSummaryBullets: [],
              biomarkers: [
                BiomarkerData(
                  name: "Fasting Glucose",
                  value: 115,
                  unit: "mg/dL",
                  refMin: 70,
                  refMax: 99,
                  refIntervalText: "70 - 99",
                  isHigh: true,
                ),
                BiomarkerData(
                  name: "LDL Cholesterol",
                  value: 142,
                  unit: "mg/dL",
                  refMin: 0,
                  refMax: 129,
                  refIntervalText: "0 - 129",
                  isHigh: true,
                ),
                BiomarkerData(
                  name: "HDL Cholesterol",
                  value: 52,
                  unit: "mg/dL",
                  refMin: 40,
                  refMax: 90,
                  refIntervalText: "40 - 90",
                ),
                BiomarkerData(
                  name: "Triglycerides",
                  value: 128,
                  unit: "mg/dL",
                  refMin: 40,
                  refMax: 149,
                  refIntervalText: "40 - 149",
                ),
                BiomarkerData(
                  name: "Hemoglobin (Hb)",
                  value: 14.8,
                  unit: "g/dL",
                  refMin: 13.5,
                  refMax: 17.5,
                  refIntervalText: "13.5 - 17.5",
                ),
                BiomarkerData(
                  name: "25-OH Vitamin D",
                  value: 34,
                  unit: "ng/mL",
                  refMin: 30,
                  refMax: 100,
                  refIntervalText: "30 - 100",
                ),
              ],
            ),
            LabReportModel(
              id: "REP-02",
              title: "Fasting Blood Glucose & Full Blood Count",
              labName: "Nawaloka Metropolis Laboratory",
              date: "23 OCT 2026",
              source: "Manual Upload",
              abnormalCount: 1,
              totalBiomarkers: 2,
              aiSummaryBullets: [],
              biomarkers: [
                BiomarkerData(
                  name: "Fasting Glucose",
                  value: 108,
                  unit: "mg/dL",
                  refMin: 70,
                  refMax: 99,
                  refIntervalText: "70 - 99",
                  isHigh: true,
                ),
                BiomarkerData(
                  name: "Hemoglobin (Hb)",
                  value: 14.6,
                  unit: "g/dL",
                  refMin: 13.5,
                  refMax: 17.5,
                  refIntervalText: "13.5 - 17.5",
                ),
              ],
            ),
          ];

    return Scaffold(
      backgroundColor: BioLensColors.mintBackground,
      body: AmbientGlowBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top Green Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                decoration: const BoxDecoration(color: BioLensColors.forest),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              "EXTERNAL DOCTOR READ-ONLY PORTAL • $sessionTitle",
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            "Patient: Randinu Perera • Verified Records",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          size: 20,
                          color: Colors.white,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Notice: Unbiased Clinical View (AI Analysis Excluded)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: BioLensColors.mint,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: BioLensColors.forest.withValues(alpha: 0.15),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.verified_outlined,
                              color: BioLensColors.forest,
                              size: 24,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: RichText(
                                text: const TextSpan(
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: BioLensColors.textSecondary,
                                    height: 1.4,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: "Unbiased Clinical View: ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: BioLensColors.forest,
                                      ),
                                    ),
                                    TextSpan(
                                      text: "Displays only certified laboratory measurements and original files. AI interpretations are strictly excluded to preserve independent physician judgment.",
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Shared Reports Rendered as Big Separate Sections
                      ...displayReports.asMap().entries.map((entry) {
                        final int index = entry.key + 1;
                        final LabReportModel report = entry.value;
                        return _buildReportSection(context, index, report);
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportSection(
    BuildContext context,
    int sectionIndex,
    LabReportModel report,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [BioLensColors.surfaceSoft, BioLensColors.surfaceTinted],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: BioLensColors.border, width: 1.2),
        boxShadow: BioLensShapes.subtleGreenHalo,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header: Number & Title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: ShapeDecoration(
                        color: BioLensColors.forest,
                        shape: BioLensShapes.superellipse(radius: 8),
                      ),
                      child: Text(
                        "REPORT #$sectionIndex",
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      report.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: ShapeDecoration(
                  color: BioLensColors.mint,
                  shape: BioLensShapes.superellipse(radius: 12),
                ),
                child: Text(
                  report.date,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: BioLensColors.forest,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            report.labName,
            style: const TextStyle(
              fontSize: 13.5,
              color: BioLensColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Divider(color: BioLensColors.border, height: 24),

          // File Attachment of Original Report
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: BioLensColors.border, width: 1.2),
              boxShadow: BioLensShapes.subtleGreenHalo,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: BioLensColors.dangerLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: BioLensColors.danger,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${report.title.replaceAll(' ', '_')}.pdf",
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        "Original Certified Laboratory Document • 2.4 MB",
                        style: TextStyle(
                          fontSize: 12,
                          color: BioLensColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          "Downloading original certified PDF for ${report.title}...",
                        ),
                        backgroundColor: BioLensColors.forest,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.download_rounded,
                    color: BioLensColors.forest,
                    size: 22,
                  ),
                  tooltip: "Download Original Document",
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Verified Biomarkers Subheading
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Extracted Biomarkers (${report.biomarkers.length})",
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: BioLensColors.forest,
                ),
              ),
              const Text(
                "Verified Value / Reference Range",
                style: TextStyle(
                  fontSize: 12,
                  color: BioLensColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Biomarker cards / rows
          if (report.biomarkers.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                "No quantitative discrete biomarkers extracted from this document.",
                style: TextStyle(fontSize: 13, color: BioLensColors.textMuted),
              ),
            )
          else
            ...report.biomarkers.map((b) => _buildBiomarkerTile(b)),
        ],
      ),
    );
  }

  Widget _buildBiomarkerTile(BiomarkerData biomarker) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: biomarker.isHigh
              ? BioLensColors.danger.withValues(alpha: 0.3)
              : BioLensColors.border,
          width: biomarker.isHigh ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  biomarker.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: BioLensColors.textPrimary,
                  ),
                ),
              ),
              RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 14),
                  children: [
                    TextSpan(
                      text: "${biomarker.value} ${biomarker.unit} ",
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: biomarker.isHigh
                            ? BioLensColors.danger
                            : BioLensColors.forest,
                      ),
                    ),
                    TextSpan(
                      text: "(Ref: ${biomarker.refIntervalText})",
                      style: const TextStyle(
                        color: BioLensColors.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          BiomarkerRangeBar(
            currentValue: biomarker.value,
            refMin: biomarker.refMin,
            refMax: biomarker.refMax,
            isHigh: biomarker.isHigh,
            isLow: biomarker.isLow,
            trackHeight: 6,
            dotDiameter: 12,
          ),
        ],
      ),
    );
  }
}
