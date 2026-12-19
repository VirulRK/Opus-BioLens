import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/reports_store.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class UploadReportModal extends StatefulWidget {
  final ReportsStore reportsStore;

  const UploadReportModal({super.key, required this.reportsStore});

  static void show(BuildContext context, ReportsStore reportsStore) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => UploadReportModal(reportsStore: reportsStore),
    );
  }

  @override
  State<UploadReportModal> createState() => _UploadReportModalState();
}

class _UploadReportModalState extends State<UploadReportModal> {
  int _selectedSourceIndex = 1; // 0: Take Photo, 1: PDF Document, 2: Image
  bool _isProcessing = false;
  int _processingStage = 0; // 1 to 5

  void _start5StageProcessing() async {
    final String sourceLabel = _selectedSourceIndex == 0
        ? "Camera Scan"
        : (_selectedSourceIndex == 1 ? "PDF Upload" : "Image Gallery");

    final reportId = "REP-0${widget.reportsStore.reports.length + 1}";

    // Create the new report in processing state
    final newReport = LabReportModel(
      id: reportId,
      title: "HbA1c & Fasting Lipid Profile",
      labName: "Lanka Hospitals Diagnostics",
      date: "25 OCT 2026",
      source: sourceLabel,
      abnormalCount: 1,
      totalBiomarkers: 4,
      isProcessing: true,
      isAiAnalyzed: false,
      hasAiAnalysisFailed: false,
      aiSummaryBullets: [
        "HbA1c measured at 6.1%, indicating an early pre-diabetic glycemic range.",
        "PII credentials were automatically stripped before OCR parsing.",
        "Triglyceride levels are optimal at 118 mg/dL.",
      ],
      biomarkers: [
        BiomarkerData(
          name: "HbA1c",
          value: 6.1,
          unit: "%",
          refMin: 4.0,
          refMax: 5.6,
          refIntervalText: "4.0 - 5.6",
          isHigh: true,
        ),
        BiomarkerData(
          name: "Total Cholesterol",
          value: 185,
          unit: "mg/dL",
          refMin: 125,
          refMax: 200,
          refIntervalText: "125 - 200",
        ),
      ],
    );

    widget.reportsStore.addReport(newReport);

    setState(() {
      _isProcessing = true;
      _processingStage = 1;
    });

    for (int i = 1; i <= 5; i++) {
      await Future.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      setState(() {
        _processingStage = i;
      });
    }

    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    widget.reportsStore.updateReportProcessing(
      reportId,
      isProcessing: false,
      isAiAnalyzed: true,
      hasAiAnalysisFailed: false,
    );

    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Report '${newReport.title}' processed and added!",
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        backgroundColor: BioLensColors.forest,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: BioLensShapes.subtleGreenHalo,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: _isProcessing
                ? _buildProcessingView()
                : _buildCompactFormView(),
          ),
        ),
      ),
    );
  }

  // --- Compact Form View (No Title & Lab Inputs, 3 Source Buttons, Borderless Small Privacy Note) ---
  Widget _buildCompactFormView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                "Upload Report",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: BioLensColors.forest,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: BioLensColors.scaffoldBackground,
                  shape: BoxShape.circle,
                  border: Border.all(color: BioLensColors.border),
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
        const SizedBox(height: 18),

        // 3 Upload Solution Buttons: Photo, PDF, Image
        Row(
          children: [
            Expanded(
              child: _buildUploadOptionCard(
                index: 0,
                icon: Icons.camera_alt_outlined,
                title: "Photo",
                subtitle: "Camera Scan",
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildUploadOptionCard(
                index: 1,
                icon: Icons.picture_as_pdf_outlined,
                title: "PDF File",
                subtitle: "Document",
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildUploadOptionCard(
                index: 2,
                icon: Icons.image_outlined,
                title: "Image",
                subtitle: "Gallery / JPG",
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Borderless Privacy Guarantee Note in Smaller Text
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.shield_outlined,
                size: 16,
                color: BioLensColors.forest,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 12.5,
                    color: BioLensColors.textMuted,
                    height: 1.35,
                  ),
                  children: [
                    TextSpan(
                      text: "Privacy Guaranteed: ",
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: BioLensColors.forest,
                      ),
                    ),
                    TextSpan(
                      text: "PII (Name, NIC, Phone) is automatically stripped before OCR and AI analysis.",
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // "Process" Button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _start5StageProcessing,
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.forest,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
            ),
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Process",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProcessingView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Processing Lab Report...",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: BioLensColors.forest,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          "Executing medical extraction and anonymization:",
          style: TextStyle(fontSize: 13.5, color: BioLensColors.textSecondary),
        ),
        const SizedBox(height: 18),

        _buildStageItem(1, "1. Report received & validated"),
        _buildStageItem(2, "2. Extracting medical information (OCR)"),
        _buildStageItem(3, "3. Stripping PII (Name, NIC, Phone Number)"),
        _buildStageItem(4, "4. Encrypting & storing clinical data"),
        _buildStageItem(5, "5. Generating AI insights & biomarker trends"),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildStageItem(int stageNumber, String label) {
    final bool isDone = _processingStage > stageNumber;
    final bool isCurrent = _processingStage == stageNumber;

    Widget icon;
    Color textColor;

    if (isDone) {
      icon = const Icon(
        Icons.check_circle_rounded,
        color: BioLensColors.emerald,
        size: 22,
      );
      textColor = BioLensColors.textPrimary;
    } else if (isCurrent) {
      icon = const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          color: BioLensColors.forest,
        ),
      );
      textColor = BioLensColors.forest;
    } else {
      icon = const Icon(
        Icons.hourglass_empty_rounded,
        color: BioLensColors.border,
        size: 18,
      );
      textColor = BioLensColors.textMuted;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isCurrent ? BioLensColors.mint : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrent ? BioLensColors.forest : BioLensColors.border,
          width: isCurrent ? 1.6 : 1.2,
        ),
      ),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadOptionCard({
    required int index,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final bool isSelected = _selectedSourceIndex == index;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedSourceIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? BioLensColors.mint : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? BioLensColors.forest : BioLensColors.border,
            width: isSelected ? 1.8 : 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: BioLensColors.forest.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : BioLensShapes.subtleGreenHalo,
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white
                    : BioLensColors.scaffoldBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 22,
                color: isSelected
                    ? BioLensColors.forest
                    : BioLensColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: isSelected
                    ? BioLensColors.forest
                    : BioLensColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: BioLensColors.textMuted,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
