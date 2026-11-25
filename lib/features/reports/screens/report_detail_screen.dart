import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/lab_report_model.dart';

class ReportDetailScreen extends StatelessWidget {
  final LabReportModel report;
  final VoidCallback onShareWithDoctor;
  final ValueChanged<String> onAskAiWithContext;

  const ReportDetailScreen({
    super.key,
    required this.report,
    required this.onShareWithDoctor,
    required this.onAskAiWithContext,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(report.title)),
      body: const Center(child: Text('Report Detail Placeholder')),
    );
  }
}
