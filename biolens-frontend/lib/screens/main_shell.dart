import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/biolens_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/notification_sheet.dart';
import '../widgets/settings_modal.dart';
import '../widgets/profile_modal.dart';
import 'home/home_tab.dart';
import 'reports/reports_tab.dart';
import 'chat/ai_chat_tab.dart';
import 'doctor_share/doctor_share_tab.dart';
import 'family/family_tab.dart';
import 'support/support_modal.dart';

class MainShell extends StatelessWidget {
  final BioLensAppState appState;

  const MainShell({super.key, required this.appState});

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
                  onOpenNotifications: () =>
                      NotificationsModalSheet.show(context),
                  onOpenSupport: () =>
                      CustomerSupportModal.show(context, appState),
                  onOpenSettings: () =>
                      SettingsModalSheet.show(context, appState),
                  onOpenProfile: () =>
                      ProfileDetailModalSheet.show(context, appState),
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
