import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/features/chat/screens/ai_chat_tab.dart';

void main() {
  testWidgets('AiChatTab renders starter prompts and sends a message', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final appState = BioLensAppState();
    final initialCount = appState.chat.chatMessages.length;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AiChatTab(chatState: appState.chat)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI Health Assistant'), findsOneWidget);
    expect(find.text('Explain abnormal results'), findsOneWidget);

    await tester.tap(find.text('Explain abnormal results'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(appState.chat.chatMessages.length, greaterThan(initialCount));
  });
}
