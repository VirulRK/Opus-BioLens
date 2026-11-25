import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/reports_store.dart';

import '../state/home_state.dart';

class HomeTab extends StatelessWidget {
  final HomeState homeState;
  final ReportsStore reportsStore;

  const HomeTab({
    super.key,
    required this.homeState,
    required this.reportsStore,
  });

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Home Module Placeholder'));
  }
}
