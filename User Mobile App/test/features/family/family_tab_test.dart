import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/widgets/top_glass_notification_banner.dart';
import 'package:biolens/features/family/screens/family_tab.dart';

void main() {
  testWidgets(
    'FamilyTab invite, request center approval, and child profile creation test',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final appState = BioLensAppState();

      await tester.pumpWidget(
        MaterialApp(
          home: TopGlassNotificationBanner(
            key: TopGlassNotificationManager.bannerKey,
            child: Scaffold(
              body: FamilyTab(
                familyState: appState.family,
                sessionState: appState.session,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Family'), findsOneWidget);
      expect(find.text('What I have access to'), findsOneWidget);
      expect(
        find.text('What other profiles have access to my profile'),
        findsOneWidget,
      );
      expect(find.widgetWithText(ElevatedButton, 'Switch'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'ni');
      await tester.pumpAndSettle();
      await tester.tap(find.text('@nimal_p'));
      await tester.pumpAndSettle();

      expect(find.text('Their profile will see you as: Son'), findsOneWidget);

      await tester.ensureVisible(find.text('Send Invite'));
      await tester.tap(find.text('Send Invite'));
      await tester.pumpAndSettle();

      expect(appState.family.sentInvites.length, 1);
      expect(appState.family.sentInvites.first.username, 'nimal_p');

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.mark_email_unread_outlined));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Approve'));
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Yes, Accept'));
      await tester.pumpAndSettle();

      expect(appState.family.pendingRequest, isNull);
      expect(
        appState.family.familyProfiles.any((p) => p.name == 'Nimal Perera'),
        isTrue,
      );

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Creating child profile').first);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Kavindu Perera');
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(ElevatedButton, 'Create Child Profile'),
      );
      await tester.pumpAndSettle();

      final child = appState.family.familyProfiles.firstWhere(
        (p) => p.name == 'Kavindu Perera',
      );
      expect(child.relationship, 'Child');
      expect(child.role, AccessRole.privileged);
      expect(child.iHaveAccess, isTrue);
    },
  );
}
