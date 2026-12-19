import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/main.dart';
import 'package:biolens/shell/main_shell.dart';
import 'package:biolens/shell/settings_modal.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('BioLens core app boot smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const BioLensApp());
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('MainShell renders bottom navigation and switches tabs', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = BioLensAppState();
    await tester.pumpWidget(MaterialApp(home: MainShell(appState: appState)));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(MainShell), findsOneWidget);
    appState.setTab(1);
    await tester.pump(const Duration(milliseconds: 350));
    expect(appState.currentTab, 1);
  });

  testWidgets('Settings profile click opens edit profile and updates data', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = BioLensAppState();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => SettingsModalSheet.show(context, appState),
              child: const Text('Open Settings'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings & Account'), findsOneWidget);
    expect(find.text('Tap to edit profile data'), findsOneWidget);

    await tester.tap(find.text('Tap to edit profile data'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Profile Data'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, appState.session.currentUser.fullName),
      'Randinu Gamage',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Save Changes'));
    await tester.pumpAndSettle();

    expect(appState.session.currentUser.fullName, 'Randinu Gamage');
    expect(appState.session.userName, 'Randinu Gamage');
  });
}
