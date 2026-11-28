import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/features/home/screens/home_tab.dart';

void main() {
  testWidgets(
    'HomeTab action plan, no crosshair, and trajectory see all modal test',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final appState = BioLensAppState();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeTab(
              homeState: appState.home,
              reportsStore: appState.reportsStore,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Action Plan:'), findsOneWidget);
      expect(find.text('Key Biomarkers'), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsNothing);
      expect(find.text('Biomarker Trajectory'), findsOneWidget);

      await tester.tap(find.text('See All').last);
      await tester.pumpAndSettle();

      expect(find.text('Suggested Clinical Categories'), findsOneWidget);
      expect(find.text('Lipid Profile'), findsOneWidget);
      expect(find.text('Active Graphs'), findsOneWidget);

      await tester.tap(find.text('Lipid Profile'));
      await tester.pumpAndSettle();

      expect(
        appState.home.trajectoryBiomarkers.contains('LDL Cholesterol'),
        isTrue,
      );
      expect(
        appState.home.trajectoryBiomarkers.contains('Triglycerides'),
        isTrue,
      );
    },
  );
}
