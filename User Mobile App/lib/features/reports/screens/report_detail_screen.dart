import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/trend_line_chart.dart';
import 'package:biolens/core/widgets/biomarker_range_bar.dart';
import 'package:biolens/core/widgets/ambient_glow_background.dart';

class ReportDetailScreen extends StatefulWidget {
  final LabReportModel report;
  final List<LabReportModel>? allReports;
  final VoidCallback onShareWithDoctor;
  final ValueChanged<String> onAskAiWithContext;

  const ReportDetailScreen({
    super.key,
    required this.report,
    this.allReports,
    required this.onShareWithDoctor,
    required this.onAskAiWithContext,
  });

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  bool _isPdfDropdownOpen = false;
  String? _expandedBiomarker;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BioLensColors.mintBackground,
      body: AmbientGlowBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top Nav Row
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: ShapeDecoration(
                          color: Colors.white,
                          shape: BioLensShapes.superellipse(
                            radius: 14,
                            side: const BorderSide(
                              color: BioLensColors.border,
                              width: 1.2,
                            ),
                          ),
                          shadows: BioLensShapes.subtleGreenHalo,
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          size: 22,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: ShapeDecoration(
                        color: BioLensColors.mint,
                        shape: BioLensShapes.superellipse(radius: 16),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            size: 16,
                            color: BioLensColors.forest,
                          ),
                          SizedBox(width: 6),
                          Text(
                            "PII Anonymized",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: BioLensColors.forest,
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
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 95),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Main Title Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(22),
                        decoration: ShapeDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              BioLensColors.surfaceSoft,
                              BioLensColors.surfaceTinted,
                            ],
                          ),
                          shape: BioLensShapes.superellipse(
                            radius: 24,
                            side: const BorderSide(
                              color: BioLensColors.border,
                              width: 1.2,
                            ),
                          ),
                          shadows: BioLensShapes.subtleGreenHalo,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.report.title,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: BioLensColors.textPrimary,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Line 1: Lab source + "Uploaded by you" indicator for user uploads
                            Row(
                              children: [
                                Icon(
                                  widget.report.isLabDelivered
                                      ? Icons.verified_rounded
                                      : Icons.person_outline_rounded,
                                  size: 16,
                                  color: widget.report.isLabDelivered
                                      ? BioLensColors.forest
                                      : BioLensColors.tealAccent,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    widget.report.isLabDelivered
                                        ? widget.report.labName
                                        : "${widget.report.labName} • Uploaded by you",
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: widget.report.isLabDelivered
                                          ? BioLensColors.forest
                                          : BioLensColors.tealAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            // Line 2: Date & Biomarker count
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 14,
                                      color: BioLensColors.textMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      widget.report.date,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        color: BioLensColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: BioLensColors.mint,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    "${widget.report.totalBiomarkers} Biomarkers",
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: BioLensColors.forest,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Controls Row: Original PDF Dropdown Button + Share Button (Directs to Doctor Share)
                            Row(
                              children: [
                                // Original PDF Dropdown Toggle
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      setState(() {
                                        _isPdfDropdownOpen =
                                            !_isPdfDropdownOpen;
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(18),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      decoration: ShapeDecoration(
                                        color: _isPdfDropdownOpen
                                            ? BioLensColors.forest
                                            : BioLensColors.mint,
                                        shape: BioLensShapes.superellipse(
                                          radius: 16,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.picture_as_pdf_outlined,
                                            size: 17,
                                            color: _isPdfDropdownOpen
                                                ? Colors.white
                                                : BioLensColors.forest,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            "Original PDF",
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: _isPdfDropdownOpen
                                                  ? Colors.white
                                                  : BioLensColors.forest,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            _isPdfDropdownOpen
                                                ? Icons
                                                      .keyboard_arrow_up_rounded
                                                : Icons
                                                      .keyboard_arrow_down_rounded,
                                            size: 18,
                                            color: _isPdfDropdownOpen
                                                ? Colors.white
                                                : BioLensColors.forest,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),

                                // Share Button (Directs to Doctor Share tab with report preselected)
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      widget.onShareWithDoctor();
                                      Navigator.pop(context);
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            "Sharing '${widget.report.title}' with doctor.",
                                          ),
                                          backgroundColor: BioLensColors.forest,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(18),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      decoration: ShapeDecoration(
                                        color: Colors.white,
                                        shape: BioLensShapes.superellipse(
                                          radius: 16,
                                          side: const BorderSide(
                                            color: BioLensColors.border,
                                            width: 1.2,
                                          ),
                                        ),
                                        shadows: BioLensShapes.subtleGreenHalo,
                                      ),
                                      child: const Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.qr_code_2_rounded,
                                            size: 17,
                                            color: BioLensColors.forest,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            "Share",
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: BioLensColors.forest,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Original PDF Dropdown Attachment Section
                            if (_isPdfDropdownOpen) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: ShapeDecoration(
                                  color: BioLensColors.scaffoldBackground,
                                  shape: BioLensShapes.superellipse(
                                    radius: 16,
                                    side: const BorderSide(
                                      color: BioLensColors.border,
                                      width: 1.2,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: ShapeDecoration(
                                        color: BioLensColors.mint,
                                        shape: BioLensShapes.superellipse(
                                          radius: 12,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.picture_as_pdf_rounded,
                                        color: BioLensColors.forest,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "${widget.report.labName.replaceAll(' ', '_')}_Official_Result.pdf",
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: BioLensColors.textPrimary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 3),
                                          const Text(
                                            "2.4 MB • Cryptographically Signed",
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: BioLensColors.textMuted,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),

                                    // Download Button Icon
                                    InkWell(
                                      onTap: () {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              "Downloading '${widget.report.title}.pdf' to device...",
                                            ),
                                            backgroundColor:
                                                BioLensColors.forest,
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      },
                                      borderRadius: BorderRadius.circular(14),
                                      child: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: ShapeDecoration(
                                          color: BioLensColors.forest,
                                          shape: BioLensShapes.superellipse(
                                            radius: 12,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.download_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 1. AI Summary Card (or Failed Analysis Banner)
                      if (widget.report.hasAiAnalysisFailed)
                        _buildFailedAnalysisCard()
                      else
                        _buildAiSummaryCard(),
                      const SizedBox(height: 24),

                      // 2. Biomarkers Section Header
                      const Text(
                        "Extracted Biomarkers & Range Bars",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: BioLensColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (widget.report.biomarkers.isEmpty)
                        _buildEmptyBiomarkersCard()
                      else
                        // List of Visual Biomarker Cards with Red Non-Healthy Zones & Current Amount Dot
                        ...widget.report.biomarkers.map(
                          (bio) => _buildBiomarkerRangeCard(bio),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),

      // Floating "Ask AI About This Report" Button
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton.icon(
            onPressed: () {
              widget.onAskAiWithContext(
                "${widget.report.title} (${widget.report.date})",
              );
              Navigator.pop(context);
            },
            icon: const Icon(Icons.auto_awesome, size: 20),
            label: const Text(
              "Ask AI About This Report",
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.forest,
              foregroundColor: Colors.white,
              shape: BioLensShapes.superellipse(radius: 24) as OutlinedBorder,
              elevation: 4,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFailedAnalysisCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 18),
      decoration: ShapeDecoration(
        color: BioLensColors.dangerLight,
        shape: BioLensShapes.superellipse(
          radius: 24,
          side: BorderSide(
            color: BioLensColors.danger.withValues(alpha: 0.35),
            width: 1.2,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: BioLensColors.danger,
                size: 18,
              ),
              SizedBox(width: 8),
              Text(
                "EXTRACTION / ANALYSIS FAILED",
                style: TextStyle(
                  color: BioLensColors.danger,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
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
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: BioLensColors.danger,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      bullet,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: BioLensColors.textPrimary,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyBiomarkersCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: BioLensShapes.superellipse(
          radius: 20,
          side: const BorderSide(color: BioLensColors.border, width: 1.2),
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.science_outlined,
            size: 30,
            color: BioLensColors.textMuted,
          ),
          SizedBox(height: 10),
          Text(
            "No biomarkers extracted for this report",
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: BioLensColors.textPrimary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            "Re-upload a clear printed PDF or high-resolution photo to view biomarker ranges and trends.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: BioLensColors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  // --- AI Summary Card (Green forest card matching Home tab with embedded small disclaimer) ---
  Widget _buildAiSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
      decoration: ShapeDecoration(
        color: BioLensColors.forest,
        shape: BioLensShapes.superellipse(radius: 26),
        shadows: [
          BoxShadow(
            color: BioLensColors.forest.withValues(alpha: 0.32),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tag Badge
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Text(
                "AI HEALTH SUMMARY",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Bullets
          ...widget.report.aiSummaryBullets.map(
            (bullet) => Padding(
              padding: const EdgeInsets.only(bottom: 10.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "• ",
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      bullet,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.94),
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Embedded disclaimer at the bottom as small subtle text
          Divider(color: Colors.white.withValues(alpha: 0.2), height: 16),
          const SizedBox(height: 2),
          Text(
            "Educational Insight: AI summary provides supplementary clinical context and does not replace professional medical diagnosis from your physician.",
            style: TextStyle(
              fontSize: 11.5,
              color: Colors.white.withValues(alpha: 0.72),
              height: 1.35,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBiomarkerRangeCard(BiomarkerData bio) {
    final bool isExpanded = _expandedBiomarker == bio.name;
    final bool isAbnormal = bio.isHigh || bio.isLow;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: ShapeDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [BioLensColors.surfaceSoft, BioLensColors.surfaceTinted],
        ),
        shape: BioLensShapes.superellipse(
          radius: 20,
          side: BorderSide(
            color: isAbnormal
                ? BioLensColors.danger.withValues(alpha: 0.35)
                : BioLensColors.border,
            width: 1.2,
          ),
        ),
        shadows: BioLensShapes.subtleGreenHalo,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _expandedBiomarker = isExpanded ? null : bio.name;
              });
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        bio.name,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: ShapeDecoration(
                          color: isAbnormal
                              ? BioLensColors.dangerLight
                              : BioLensColors.mint,
                          shape: BioLensShapes.superellipse(radius: 8),
                        ),
                        child: Text(
                          bio.isHigh
                              ? "High"
                              : bio.isLow
                              ? "Low"
                              : "Normal",
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: isAbnormal
                                ? BioLensColors.danger
                                : BioLensColors.forest,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "${bio.value} ${bio.unit}",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: isAbnormal
                              ? BioLensColors.danger
                              : BioLensColors.forest,
                        ),
                      ),
                      Text(
                        "Ref: ${bio.refIntervalText} ${bio.unit}",
                        style: const TextStyle(
                          fontSize: 13,
                          color: BioLensColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Range Track Bar with Less Saturated Red Non-Healthy Zones and Brighter Green Suitable Zone
                  BiomarkerRangeBar(
                    currentValue: bio.value,
                    refMin: bio.refMin,
                    refMax: bio.refMax,
                    isHigh: bio.isHigh,
                    isLow: bio.isLow,
                    trackHeight: 7,
                    dotDiameter: 13,
                  ),
                ],
              ),
            ),
          ),

          // Tap to expand historical trend
          if (isExpanded) ...[
            const Divider(color: BioLensColors.border, height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: TrendLineChartWidget(
                biomarkerName: bio.name,
                canonicalKey: bio.canonicalKey,
                title: "${bio.name} History",
                refIntervalText: "Ref: ${bio.refIntervalText} ${bio.unit}",
                refMin: bio.refMin,
                refMax: bio.refMax,
                reports: widget.allReports,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
