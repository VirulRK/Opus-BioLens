import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/reports_store.dart';

class SelectReportScreen extends StatelessWidget {
  final ReportsStore reportsStore;
  final List<String> initiallySelectedIds;

  const SelectReportScreen({
    super.key,
    required this.reportsStore,
    this.initiallySelectedIds = const [],
  });

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Select Report Placeholder')),
    );
  }
}
