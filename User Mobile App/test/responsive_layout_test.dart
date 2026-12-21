import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/theme/biolens_responsive.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/features/auth/screens/login_screen.dart';
import 'package:biolens/features/auth/screens/onboarding_screen.dart';
import 'package:biolens/features/doctor_share/screens/doctor_view_screen.dart';
import 'package:biolens/features/doctor_share/screens/select_report_screen.dart';
import 'package:biolens/features/home/widgets/goal_modal.dart';
import 'package:biolens/features/reports/screens/print_preview_dialog.dart';
import 'package:biolens/features/reports/screens/upload_report_modal.dart';
import 'package:biolens/shell/main_shell.dart';
import 'package:biolens/shell/notification_sheet.dart';
import 'package:biolens/shell/profile_modal.dart';
import 'package:biolens/shell/settings_modal.dart';
import 'package:biolens/shell/support_modal.dart';

Widget _themedHarness(Widget home, {double textScale = 1.0}) {
  return MaterialApp(
    theme: BioLensTheme.lightTheme,
    builder: (context, child) {
      final mediaQuery = MediaQuery.of(context);
      return MediaQuery(
        data: mediaQuery.copyWith(
          textScaler: TextScaler.linear(textScale)
              .clamp(minScaleFactor: 0.9, maxScaleFactor: 1.25),
        ),
        child: child ?? const SizedBox.shrink(),
      );
    },
    home: home,
  );
}

void main() {
  final viewports = <String, Size>{
    'Small Phone (320x568)': const Size(320, 568),
    'Android 20:10 Compact (360x720)': const Size(360, 720),
    'Android 20:9 (360x800)': const Size(360, 800),
    'iPhone 19.5:10 (390x760)': const Size(390, 760),
    'iPhone 19.5:9 (393x852)': const Size(393, 852),
  };

  for (final entry in viewports.entries) {
    testWidgets('MainShell all 5 tabs render cleanly on ${entry.key}', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final appState = BioLensAppState();
      await tester.pumpWidget(_themedHarness(MainShell(appState: appState)));
      await tester.pump(const Duration(milliseconds: 350));

      for (var tab = 0; tab < 5; tab++) {
        appState.setTab(tab);
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('MainShell tabs render cleanly at 1.25x text scale on 360x720', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final appState = BioLensAppState();
    await tester.pumpWidget(
      _themedHarness(MainShell(appState: appState), textScale: 1.25),
    );
    await tester.pump(const Duration(milliseconds: 350));

    for (var tab = 0; tab < 5; tab++) {
      appState.setTab(tab);
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Secondary screens and modals render cleanly on 320x568', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final appState = BioLensAppState();

    // Onboarding & Login
    await tester.pumpWidget(
      _themedHarness(OnboardingScreen(onContinue: () {})),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _themedHarness(
        LoginScreen(
          authState: appState.auth,
          sessionState: appState.session,
          onLoginSuccess: (_) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);

    // SelectReportScreen
    await tester.pumpWidget(
      _themedHarness(SelectReportScreen(reportsStore: appState.reportsStore)),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);

    // DoctorViewScreen (preview of doctor portal)
    await tester.pumpWidget(
      _themedHarness(
        DoctorViewScreen(
          reports: appState.reportsStore.reports,
          sessionTitle: 'Dr. Perera — Family GP',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);

    // PrintPreviewDialog
    await tester.pumpWidget(
      _themedHarness(
        Scaffold(
          body: PrintPreviewDialog(report: appState.reportsStore.reports.first),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);

    // Modals: Upload, Support, Settings, Profile, Notifications, Goal
    final modalWidgets = <Widget>[
      UploadReportModal(reportsStore: appState.reportsStore),
      CustomerSupportModal(appState: appState),
      SettingsModalSheet(appState: appState),
      ProfileDetailModalSheet(appState: appState),
      NotificationsModalSheet(appState: appState),
      GoalSettingModal(
        homeState: appState.home,
        reportsStore: appState.reportsStore,
      ),
    ];

    for (final modal in modalWidgets) {
      await tester.pumpWidget(
        _themedHarness(
          Scaffold(
            body: Align(alignment: Alignment.bottomCenter, child: modal),
          ),
          textScale: 1.15,
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    }

    expect(BioLensResponsive.maxPhoneContentWidth, 480);
  });
}
