import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/navigation/route_args.dart';
import 'package:biolens/core/state/reports_store.dart';

import '../screens/report_detail_screen.dart';

class ReportsRouter {
  ReportsRouter._();

  static const String reportDetail = '/reports/detail';

  static Route<dynamic>? onGenerateRoute(
    RouteSettings settings, {
    required ReportsStore reportsStore,
    required VoidCallback onShareWithDoctor,
    required ValueChanged<String> onAskAiWithContext,
  }) {
    if (settings.name == reportDetail) {
      final args = settings.arguments;
      if (args is ReportDetailArgs) {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ReportDetailScreen(
            report: args.report,
            allReports: reportsStore.reports,
            onShareWithDoctor: onShareWithDoctor,
            onAskAiWithContext: onAskAiWithContext,
          ),
        );
      }
    }
    return null;
  }
}
