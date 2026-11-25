import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/reports_store.dart';

import '../state/doctor_share_state.dart';

class DoctorShareTab extends StatelessWidget {
  final DoctorShareState doctorShareState;
  final ReportsStore reportsStore;
  final bool isViewOnly;

  const DoctorShareTab({
    super.key,
    required this.doctorShareState,
    required this.reportsStore,
    this.isViewOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Doctor Share Module Placeholder'));
  }
}
