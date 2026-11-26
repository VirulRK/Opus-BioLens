import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/lab_report_model.dart';

class DoctorViewScreen extends StatelessWidget {
  final List<LabReportModel>? reports;
  final String sessionTitle;

  const DoctorViewScreen({
    super.key,
    this.reports,
    this.sessionTitle = 'Session 1',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(sessionTitle)),
      body: const Center(child: Text('Doctor View Placeholder')),
    );
  }
}
