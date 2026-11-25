import 'package:flutter/material.dart';

import '../../models/biolens_models.dart';
import '../../state/app_state.dart';
import '../../theme/biolens_theme.dart';
import '../../widgets/trend_line_chart.dart';
import 'print_preview_dialog.dart';

class ReportDetailScreen extends StatefulWidget {
  final LabReportModel report;
  final BioLensAppState appState;

  const ReportDetailScreen({
    super.key,
    required this.report,
    required this.appState,
  });

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  int _selectedView = 0; // 0: AI Analysis, 1: Original PDF
  String? _expandedBiomarker;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BioLensColors.mintBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Top Nav Row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: BioLensColors.border),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.arrow_back,
                            size: 16,
                            color: BioLensColors.textPrimary,
                          ),
                          SizedBox(width: 4),
                          Text(
                            "Back",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: BioLensColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: BioLensColors.primaryLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: BioLensColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 14,
                          color: BioLensColors.primaryDark,
                        ),
                        SizedBox(width: 4),
                        Text(
                          "PII Anonymized",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: BioLensColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Main Title Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: BioLensColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.report.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: BioLensColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.local_hospital_outlined,
                                size: 14,
                                color: BioLensColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.report.labName,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: BioLensColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "📅 Test Date: ${widget.report.date}",
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: BioLensColors.textMuted,
                                ),
                              ),
                              Text(
                                "${widget.report.totalBiomarkers} Biomarkers",
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: BioLensColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // 3-way Segment Controls: AI Analysis | Original PDF | Print PDF
                          Row(
                            children: [
                              Expanded(
                                child: _buildSegmentButton(
                                  index: 0,
                                  icon: Icons.auto_awesome,
                                  label: "AI Analysis",
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildSegmentButton(
                                  index: 1,
                                  icon: Icons.description_outlined,
                                  label: "Original PDF",
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: InkWell(
                                  onTap: () => PrintPreviewDialog.show(
                                    context,
                                    widget.report,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: BioLensColors.border,
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.print_outlined,
                                          size: 14,
                                          color: BioLensColors.textPrimary,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          "Print PDF",
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Body depends on selected segment
                    if (_selectedView == 0)
                      _buildAiAnalysisTab()
                    else
                      _buildOriginalPdfTab(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // Floating "Ask AI About This Report" Button
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              widget.appState.setTab(
                2,
                chatContext: "${widget.report.title} (${widget.report.date})",
              );
              Navigator.pop(context);
            },
            icon: const Icon(Icons.auto_awesome, size: 18),
            label: const Text(
              "Ask AI About This Report",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.primaryDark,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              elevation: 4,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAiAnalysisTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Medical Disclaimer in Amber
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: BioLensColors.attentionLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: BioLensColors.warning.withValues(alpha: 0.3),
            ),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: 16,
                color: BioLensColors.attention,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Medical Disclaimer: AI-generated information is supplementary and for educational purposes only. It does not replace professional medical advice or diagnosis.",
                  style: TextStyle(
                    fontSize: 11,
                    color: BioLensColors.attention,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // In Simple Terms Card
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
              const Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 16,
                    color: BioLensColors.primary,
                  ),
                  SizedBox(width: 6),
                  Text(
                    "In Simple Terms (Plain-Language Summary)",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...widget.report.aiSummaryBullets.map(
                (bullet) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "• ",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          bullet,
                          style: const TextStyle(
                            fontSize: 12,
                            color: BioLensColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Biomarkers Section Header
        const Text(
          "Extracted Biomarkers & Range Bars",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: BioLensColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),

        // List of Visual Biomarker Cards with Tap-To-Expand Trends
        ...widget.report.biomarkers.map((bio) => _buildBiomarkerRangeCard(bio)),
      ],
    );
  }

  Widget _buildBiomarkerRangeCard(BiomarkerData bio) {
    final bool isExpanded = _expandedBiomarker == bio.name;
    final bool isAbnormal = bio.isHigh || bio.isLow;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAbnormal
              ? BioLensColors.warning.withValues(alpha: 0.4)
              : BioLensColors.border,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _expandedBiomarker = isExpanded ? null : bio.name;
              });
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        bio.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isAbnormal
                              ? BioLensColors.attentionLight
                              : BioLensColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isAbnormal ? "⚠️ Above Range" : "✅ Normal",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isAbnormal
                                ? BioLensColors.attention
                                : BioLensColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "${bio.value} ${bio.unit}",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: isAbnormal
                              ? BioLensColors.warning
                              : BioLensColors.primaryDark,
                        ),
                      ),
                      Text(
                        "Ref: ${bio.refIntervalText} ${bio.unit}",
                        style: const TextStyle(
                          fontSize: 11,
                          color: BioLensColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Range Track Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      height: 6,
                      color: BioLensColors.mintBackground,
                      child: Stack(
                        children: [
                          Positioned(
                            left: 50,
                            right: 80,
                            top: 0,
                            bottom: 0,
                            child: Container(color: const Color(0xFFC7EDE0)),
                          ),
                          Positioned(
                            left: isAbnormal ? 180 : 100,
                            top: 0,
                            bottom: 0,
                            child: Container(
                              width: 6,
                              decoration: BoxDecoration(
                                color: isAbnormal
                                    ? BioLensColors.warning
                                    : BioLensColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Tap to expand historical trend
          if (isExpanded) ...[
            const Divider(color: BioLensColors.borderLight, height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: TrendLineChartWidget(
                title: "${bio.name} History",
                refIntervalText: "Ref: ${bio.refIntervalText} ${bio.unit}",
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOriginalPdfTab() {
    return Container(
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.report.labName.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: BioLensColors.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    "Patient: [REDACTED BY PII FILTER]",
                    style: TextStyle(
                      fontSize: 10,
                      color: BioLensColors.textMuted,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "Date: ${widget.report.date}",
                    style: const TextStyle(
                      fontSize: 10,
                      color: BioLensColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    "NIC: [ANONYMIZED]",
                    style: TextStyle(
                      fontSize: 10,
                      color: BioLensColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Privacy Banner
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: BioLensColors.mintBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: BioLensColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: const Row(
              children: [
                Text("🛡️", style: TextStyle(fontSize: 14)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "BioLens Privacy Layer: Personal credentials are masked in AI pipelines while preserving your original PDF in encrypted storage.",
                    style: TextStyle(
                      fontSize: 10.5,
                      color: BioLensColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: BioLensColors.border, width: 1.5),
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    "TEST NAME",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF4B6B94),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    "RESULT",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF4B6B94),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    "UNIT",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF4B6B94),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    "REF. INTERVAL",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF4B6B94),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Table Rows
          ...widget.report.biomarkers.map((bio) {
            final isAbnormal = bio.isHigh || bio.isLow;
            return Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: BioLensColors.borderLight,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      bio.name,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      "${bio.value.toInt()}${isAbnormal ? ' (H)' : ''}",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: isAbnormal
                            ? BioLensColors.warning
                            : BioLensColors.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      bio.unit,
                      style: const TextStyle(
                        fontSize: 11,
                        color: BioLensColors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      bio.refIntervalText,
                      style: const TextStyle(
                        fontSize: 11,
                        color: BioLensColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSegmentButton({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final bool isSelected = _selectedView == index;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedView = index;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? BioLensColors.mintBackground : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? BioLensColors.primary : BioLensColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected
                  ? BioLensColors.primaryDark
                  : BioLensColors.textPrimary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isSelected
                    ? BioLensColors.primaryDark
                    : BioLensColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
