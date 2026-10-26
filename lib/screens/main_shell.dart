import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/biolens_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/notification_sheet.dart';
import 'home/home_tab.dart';
import 'reports/reports_tab.dart';
import 'chat/ai_chat_tab.dart';
import 'doctor_share/doctor_share_tab.dart';
import 'family/family_tab.dart';
import 'support/support_modal.dart';

class MainShell extends StatelessWidget {
  final BioLensAppState appState;

  const MainShell({super.key, required this.appState});

  void _showSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: BioLensColors.primaryDark),
            SizedBox(width: 8),
            Text(
              "Privacy & Account Center",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Account Owner: Randinu Perera\nEmail: randinu@example.com\nCompliance: Sri Lanka PDPA Compliant",
              style: TextStyle(fontSize: 12, height: 1.4),
            ),
            SizedBox(height: 12),
            Divider(color: BioLensColors.border),
            SizedBox(height: 8),
            Text(
              "Automatic Anonymization (sanitizePII):",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: BioLensColors.primaryDark),
            ),
            SizedBox(height: 4),
            Text(
              "Before sending text to AI analysis models, full names, NIC numbers, and phone numbers are stripped from OCR text pipelines.",
              style: TextStyle(fontSize: 11.5, color: BioLensColors.textSecondary, height: 1.3),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        Widget body;
        switch (appState.currentTab) {
          case 0:
            body = HomeTab(appState: appState);
            break;
          case 1:
            body = ReportsTab(appState: appState);
            break;
          case 2:
            body = AiChatTab(appState: appState);
            break;
          case 3:
            body = DoctorShareTab(appState: appState);
            break;
          case 4:
            body = FamilyTab(appState: appState);
            break;
          default:
            body = HomeTab(appState: appState);
            break;
        }

        return Scaffold(
          backgroundColor: BioLensColors.mintBackground,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Persistent Top Header Bar
                AppHeaderWidget(
                  appState: appState,
                  onOpenNotifications: () => NotificationsModalSheet.show(context),
                  onOpenSupport: () => CustomerSupportModal.show(context, appState),
                  onOpenSettings: () => _showSettingsDialog(context),
                ),

                // Active Tab Screen Content
                Expanded(child: body),
              ],
            ),
          ),
          bottomNavigationBar: BioLensBottomNavBar(
            selectedIndex: appState.currentTab,
            onTabSelected: (index) => appState.setTab(index),
          ),
        );
      },
    );
  }
}
