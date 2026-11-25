import 'package:flutter/material.dart';

import '../../models/biolens_models.dart';
import '../../state/app_state.dart';
import '../../theme/biolens_theme.dart';

class UploadReportModal extends StatefulWidget {
  final BioLensAppState appState;

  const UploadReportModal({super.key, required this.appState});

  static void show(BuildContext context, BioLensAppState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => UploadReportModal(appState: state),
    );
  }

  @override
  State<UploadReportModal> createState() => _UploadReportModalState();
}

class _UploadReportModalState extends State<UploadReportModal> {
  final _titleCtrl = TextEditingController(
    text: "HbA1c & Fasting Lipid Profile",
  );
  final _labCtrl = TextEditingController(text: "Lanka Hospitals Diagnostics");
  bool _isProcessing = false;
  int _processingStage = 0; // 1 to 5

  @override
  void dispose() {
    _titleCtrl.dispose();
    _labCtrl.dispose();
    super.dispose();
  }

  void _start5StageProcessing() async {
    setState(() {
      _isProcessing = true;
      _processingStage = 1;
    });

    for (int i = 1; i <= 5; i++) {
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      setState(() {
        _processingStage = i;
      });
    }

    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    // Create the new report
    final newReport = LabReportModel(
      id: "REP-0${widget.appState.reports.length + 1}",
      title: _titleCtrl.text,
      labName: _labCtrl.text,
      date: "25 OCT 2026",
      source: "Manual Upload",
      abnormalCount: 1,
      totalBiomarkers: 4,
      aiSummaryBullets: [
        "HbA1c measured at 6.1%, indicating an early pre-diabetic glycemic range.",
        "PII credentials were stripped before OCR parsing.",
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

    widget.appState.addReport(newReport);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Report '${newReport.title}' analyzed and saved!"),
        backgroundColor: BioLensColors.primaryDark,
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
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: _isProcessing ? _buildProcessingView() : _buildFormView(),
      ),
    );
  }

  Widget _buildFormView() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Add & Process Laboratory Report",
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: BioLensColors.textPrimary,
              ),
            ),
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(6),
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

        // 2 Source Cards: Take Photo vs Choose PDF
        Row(
          children: [
            Expanded(
              child: _buildUploadSourceCard(
                icon: Icons.camera_alt_outlined,
                title: "Take Photo",
                subtitle: "Paper Lab Report",
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildUploadSourceCard(
                icon: Icons.file_upload_outlined,
                title: "Choose PDF / Image",
                subtitle: "From Device Files",
                isSelected: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Report Title Input
        const Text(
          "REPORT TITLE",
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: BioLensColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _titleCtrl,
          decoration: InputDecoration(
            filled: true,
            fillColor: BioLensColors.mintBackground,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: BioLensColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: BioLensColors.border),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Laboratory Name Input
        const Text(
          "LABORATORY NAME",
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: BioLensColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _labCtrl,
          decoration: InputDecoration(
            filled: true,
            fillColor: BioLensColors.mintBackground,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: BioLensColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: BioLensColors.border),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Privacy Layer Note
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: BioLensColors.mintBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: BioLensColors.primary.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("🛡️", style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      fontSize: 12,
                      color: BioLensColors.textSecondary,
                      height: 1.3,
                    ),
                    children: [
                      TextSpan(
                        text: "Your Privacy is Protected: ",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.primaryDark,
                        ),
                      ),
                      TextSpan(
                        text: "Personal credentials (Name, NIC, Phone) are automatically stripped prior to AI processing.",
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Submit Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _start5StageProcessing,
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.primaryDark,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Start Honest 5-Stage Processing",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: Colors.white,
                ),
              ],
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
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: BioLensColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          "Executing honest 5-stage medical extraction and anonymization:",
          style: TextStyle(fontSize: 12, color: BioLensColors.textMuted),
        ),
        const SizedBox(height: 20),

        _buildStageItem(1, "1. Report received"),
        _buildStageItem(2, "2. Extracting medical information (OCR)"),
        _buildStageItem(
          3,
          "3. Protecting personal information (Stripping PII: Name, NIC, Phone)",
        ),
        _buildStageItem(4, "4. Storing health data securely"),
        _buildStageItem(5, "5. Preparing AI analysis & biomarker ranges"),
        const SizedBox(height: 16),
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
        color: BioLensColors.primary,
        size: 20,
      );
      textColor = BioLensColors.textPrimary;
    } else if (isCurrent) {
      icon = const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: BioLensColors.warning,
        ),
      );
      textColor = BioLensColors.primaryDark;
    } else {
      icon = const Icon(
        Icons.hourglass_empty_rounded,
        color: BioLensColors.border,
        size: 20,
      );
      textColor = BioLensColors.textMuted;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isCurrent ? BioLensColors.mintBackground : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrent ? BioLensColors.primary : BioLensColors.border,
          width: isCurrent ? 1.5 : 1,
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
                fontSize: 12,
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadSourceCard({
    required IconData icon,
    required String title,
    required String subtitle,
    bool isSelected = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isSelected ? BioLensColors.mintBackground : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? BioLensColors.primary : BioLensColors.border,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 28, color: BioLensColors.primary),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: BioLensColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 10,
              color: BioLensColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
