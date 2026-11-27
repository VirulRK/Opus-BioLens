import 'package:flutter_test/flutter_test.dart';
import 'package:biolens/main.dart';

void main() {
  testWidgets('BioLens onboarding to login navigation test', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BioLensApp());

    expect(find.text('BIOLENS'), findsOneWidget);
    expect(find.text('Go to my dashboard'), findsOneWidget);

    await tester.tap(find.text('Go to my dashboard'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Welcome to BioLens'), findsOneWidget);
  });
}
