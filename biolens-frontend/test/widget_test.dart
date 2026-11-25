import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_calculator/main.dart';

void main() {
  testWidgets('BioLens onboarding to dashboard navigation test', (
    WidgetTester tester,
  ) async {
    // Build BioLens app and trigger a frame.
    await tester.pumpWidget(const BioLensApp());

    // Verify Onboarding screen is shown
    expect(find.text('BIOLENS'), findsOneWidget);
    expect(find.text('Go to my dashboard'), findsOneWidget);

    // Tap 'Go to my dashboard' to enter the main app shell
    await tester.tap(find.text('Go to my dashboard'));
    await tester.pumpAndSettle();

    // Verify Tab 1 (Home Dashboard) elements are displayed
    expect(find.text('Hello, Randinu'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('AI Chat'), findsOneWidget);
    expect(find.text('Dr. Share'), findsOneWidget);
    expect(find.text('Family'), findsOneWidget);
  });
}
