import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/reports_store.dart';

import '../state/reports_filter_state.dart';

class ReportsTab extends StatelessWidget {
  final ReportsStore reportsStore;
  final ReportsFilterState filterState;
  final bool isViewOnly;
  final VoidCallback onShareWithDoctor;
  final ValueChanged<String> onAskAiWithContext;

  const ReportsTab({
    super.key,
    required this.reportsStore,
    required this.filterState,
    this.isViewOnly = false,
    required this.onShareWithDoctor,
    required this.onAskAiWithContext,
  });

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Reports Module Placeholder'));
  }
}
