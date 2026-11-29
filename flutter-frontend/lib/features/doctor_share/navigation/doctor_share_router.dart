import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/lab_report_model.dart';
import 'package:biolens/core/navigation/route_args.dart';
import 'package:biolens/core/state/reports_store.dart';

import '../screens/doctor_view_screen.dart';
import '../screens/select_report_screen.dart';

class DoctorShareRouter {
  DoctorShareRouter._();

  static const String selectReport = '/doctor-share/select-report';
  static const String doctorView = '/doctor-share/doctor-view';

  static Route<dynamic>? onGenerateRoute(
    RouteSettings settings, {
    required ReportsStore reportsStore,
  }) {
    if (settings.name == selectReport) {
      final args = settings.arguments is SelectReportArgs
          ? settings.arguments as SelectReportArgs
          : const SelectReportArgs();
      return MaterialPageRoute<List<LabReportModel>>(
        settings: settings,
        builder: (_) => SelectReportScreen(
          reportsStore: reportsStore,
          initiallySelectedIds: args.initiallySelectedIds,
        ),
      );
    }
    if (settings.name == doctorView) {
      final args = settings.arguments;
      if (args is DoctorViewArgs) {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => DoctorViewScreen(
            reports: args.reports,
            sessionTitle: args.pass.token,
          ),
        );
      }
    }
    return null;
  }
}
