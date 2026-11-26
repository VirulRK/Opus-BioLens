import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/features/doctor_share/navigation/doctor_share_router.dart';
import 'package:biolens/features/reports/navigation/reports_router.dart';

/// Centralized route constants & delegate router.
/// Teammates never edit this file — each feature owns its own router delegate.
class AppRoutes {
  AppRoutes._();

  static const String reportDetail = ReportsRouter.reportDetail;
  static const String selectReport = DoctorShareRouter.selectReport;
  static const String doctorView = DoctorShareRouter.doctorView;
}

class AppRouter {
  AppRouter._();

  static Route<dynamic>? onGenerateRoute(
    RouteSettings settings,
    BioLensAppState appState,
  ) {
    return ReportsRouter.onGenerateRoute(
          settings,
          reportsStore: appState.reportsStore,
          onShareWithDoctor: () => appState.setTabEnum(BioLensTab.doctorShare),
          onAskAiWithContext: (ctx) =>
              appState.setTabEnum(BioLensTab.chat, chatContext: ctx),
        ) ??
        DoctorShareRouter.onGenerateRoute(
          settings,
          reportsStore: appState.reportsStore,
        );
  }
}
