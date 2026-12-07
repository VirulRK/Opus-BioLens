import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/features/reports/screens/reports_tab.dart';

void main() {
  testWidgets('ReportsTab renders seeded reports and filter chips', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = BioLensAppState();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReportsTab(
            reportsStore: appState.reportsStore,
            filterState: appState.reportsFilter,
            onShareWithDoctor: () {},
            onAskAiWithContext: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Medical Reports'), findsOneWidget);
    expect(find.text('Comprehensive Metabolic & Lipid Panel'), findsOneWidget);
    expect(appState.reportsStore.reports.length, greaterThanOrEqualTo(4));
  });
}
