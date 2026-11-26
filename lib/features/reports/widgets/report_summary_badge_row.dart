import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/lab_report_model.dart';
import 'package:biolens/core/widgets/biolens_status_badge.dart';

class ReportSummaryBadgeRow extends StatelessWidget {
  final LabReportModel report;

  const ReportSummaryBadgeRow({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        if (report.hasAiAnalysisFailed)
          BioLensStatusBadge.failed()
        else if (report.isAiAnalyzed)
          BioLensStatusBadge.aiAnalyzed(),
        BioLensStatusBadge.reviewCount(report.abnormalCount),
      ],
    );
  }
}
