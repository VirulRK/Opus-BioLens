import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/features/doctor_share/screens/doctor_share_tab.dart';

void main() {
  testWidgets('DoctorShareTab active pass edit and Code rebranding test', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = BioLensAppState();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DoctorShareTab(
            doctorShareState: appState.doctorShare,
            reportsStore: appState.reportsStore,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Active Share Session'), findsOneWidget);
    expect(find.text('Select All'), findsOneWidget);

    await tester.tap(find.text('Select All'));
    await tester.pumpAndSettle();
    expect(find.text('Deselect All'), findsOneWidget);

    await tester.tap(find.text('7 Days').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(
      appState.doctorShare.doctorPasses.first.expiryText,
      'Expires in 7 Days',
    );

    await tester.tap(find.text('Show QR'));
    await tester.pumpAndSettle();

    expect(find.text('ACCESS CODE'), findsOneWidget);
    expect(find.text('Copy Code'), findsOneWidget);
    expect(find.textContaining('OTP'), findsNothing);
  });
}
