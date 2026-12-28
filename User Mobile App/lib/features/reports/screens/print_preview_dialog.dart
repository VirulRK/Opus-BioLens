import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/utils/date_utils.dart';

class PrintPreviewDialog extends StatelessWidget {
  final LabReportModel report;
  final String? patientLabel;

  const PrintPreviewDialog({
    super.key,
    required this.report,
    this.patientLabel,
  });

  static void show(
    BuildContext context,
    LabReportModel report, {
    String? patientLabel,
  }) {
    showDialog(
      context: context,
      builder: (context) =>
          PrintPreviewDialog(report: report, patientLabel: patientLabel),
    );
  }

  @override
  Widget build(BuildContext context) {
    final generatedDate = formatBioLensDisplayDate(DateTime.now());
    final resolvedPatient = (patientLabel ?? '').trim().isNotEmpty
        ? patientLabel!.trim()
        : 'PII Protected Profile';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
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
                      'Printable Report Preview',
                      style: TextStyle(
                        fontSize: 22,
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
                        'AI-GENERATED SUPPLEMENTARY INFORMATION\nNOT AN OFFICIAL LAB REPORT',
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
                    const SizedBox(height: 14),

                    Text(
                      report.title,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Dynamic Metadata 2x2 grid
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Patient: $resolvedPatient',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: BioLensColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Test Date: ${report.date}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: BioLensColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Source Lab: ${report.labName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: BioLensColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Generated: $generatedDate',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontSize: 13,
                              color: BioLensColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: BioLensColors.border, height: 24),

                    // 1. Dynamic Plain-Language AI Summary
                    const Text(
                      'Plain-Language Summary',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (report.aiSummaryBullets.isEmpty)
                      const Text(
                        'No AI summary has been generated for this report yet.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: BioLensColors.textMuted,
                          height: 1.4,
                        ),
                      )
                    else
                      ...report.aiSummaryBullets.map(
                        (bullet) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '• $bullet',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: BioLensColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),

                    if (report.biomarkers.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Extracted Biomarkers',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...report.biomarkers.map(
                        (bio) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  bio.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: BioLensColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  '${bio.value} ${bio.unit} (${bio.status.name.toUpperCase()})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: bio.isNormal
                                        ? BioLensColors.forest
                                        : BioLensColors.danger,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: BioLensColors.attention,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Mandatory Disclaimer: Generated by BioLens AI for educational purposes only. Always consult a qualified physician for clinical diagnosis.',
                              style: TextStyle(
                                fontSize: 12.5,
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
                        content: Text(
                          "Exported '${report.title}' supplementary PDF.",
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
                  icon: const Icon(Icons.print_outlined, size: 20),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Download / Print Supplementary PDF',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BioLensColors.forest,
                    foregroundColor: Colors.white,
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
      ),
    );
  }
}
