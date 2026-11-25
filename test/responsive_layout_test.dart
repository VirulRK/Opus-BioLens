import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/shell/main_shell.dart';

void main() {
  final viewports = <String, Size>{
    'iPhone 19.5:10 (390x760)': const Size(390, 760),
    'iPhone 19.5:9 (393x852)': const Size(393, 852),
    'Android 20:10 Compact (360x720)': const Size(360, 720),
    'Android 20:10 Large (412x824)': const Size(412, 824),
    'Android 20:9 (360x800)': const Size(360, 800),
  };

  for (final entry in viewports.entries) {
    testWidgets('MainShell renders cleanly on ${entry.key}', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final appState = BioLensAppState();
      await tester.pumpWidget(MaterialApp(home: MainShell(appState: appState)));
      await tester.pump(const Duration(milliseconds: 350));

      for (var tab = 0; tab < 5; tab++) {
        appState.setTab(tab);
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);
      }
    });
  }
}
