import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/ambient_glow_background.dart';
import 'package:biolens/core/widgets/top_glass_notification_banner.dart';
import 'package:biolens/features/chat/screens/ai_chat_tab.dart';
import 'package:biolens/features/doctor_share/screens/doctor_share_tab.dart';
import 'package:biolens/features/family/screens/family_tab.dart';
import 'package:biolens/features/home/screens/home_tab.dart';
import 'package:biolens/features/reports/screens/reports_tab.dart';

import 'app_header.dart';
import 'bottom_nav_bar.dart';
import 'notification_sheet.dart';
import 'profile_modal.dart';
import 'settings_modal.dart';
import 'support_modal.dart';

class MainShell extends StatelessWidget {
  final BioLensAppState appState;

  const MainShell({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        appState,
        appState.session,
        appState.notificationState,
      ]),
      builder: (context, _) {
        final isViewOnly = appState.session.isViewOnlyMode;
        Widget body;
        switch (appState.currentTab) {
          case 0:
            body = HomeTab(
              homeState: appState.home,
              reportsStore: appState.reportsStore,
            );
            break;
          case 1:
            body = ReportsTab(
              reportsStore: appState.reportsStore,
              filterState: appState.reportsFilter,
              isViewOnly: isViewOnly,
              onShareWithDoctor: () =>
                  appState.setTabEnum(BioLensTab.doctorShare),
              onAskAiWithContext: (ctx) =>
                  appState.setTabEnum(BioLensTab.chat, chatContext: ctx),
            );
            break;
          case 2:
            body = AiChatTab(chatState: appState.chat, isViewOnly: isViewOnly);
            break;
          case 3:
            body = DoctorShareTab(
              doctorShareState: appState.doctorShare,
              reportsStore: appState.reportsStore,
              isViewOnly: isViewOnly,
            );
            break;
          case 4:
            body = FamilyTab(
              familyState: appState.family,
              sessionState: appState.session,
            );
            break;
          default:
            body = HomeTab(
              homeState: appState.home,
              reportsStore: appState.reportsStore,
            );
            break;
        }

        final bool isHome = appState.currentTab == 0;

        return TopGlassNotificationBanner(
          key: TopGlassNotificationManager.bannerKey,
          child: Scaffold(
            backgroundColor: BioLensColors.scaffoldBackground,
            body: AmbientGlowBackground(
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    if (isHome)
                      AppHeaderWidget(
                        appState: appState,
                        onOpenNotifications: () =>
                            NotificationsModalSheet.show(context, appState),
                        onOpenSupport: () =>
                            CustomerSupportModal.show(context, appState),
                        onOpenSettings: () =>
                            SettingsModalSheet.show(context, appState),
                        onOpenProfile: () =>
                            ProfileDetailModalSheet.show(context, appState),
                      )
                    else if (appState.session.isSwitchedMode)
                      _buildCaregiverSessionNotice(context),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        layoutBuilder:
                            (
                              Widget? currentChild,
                              List<Widget> previousChildren,
                            ) {
                              return Stack(
                                alignment: Alignment.topCenter,
                                children: <Widget>[
                                  ...previousChildren,
                                  ?currentChild,
                                ],
                              );
                            },
                        transitionBuilder:
                            (Widget child, Animation<double> animation) {
                              return FadeTransition(
                                opacity: CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeInOut,
                                ),
                                child: child,
                              );
                            },
                        child: KeyedSubtree(
                          key: ValueKey<int>(appState.currentTab),
                          child: body,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            bottomNavigationBar: BioLensBottomNavBar(
              selectedIndex: appState.currentTab,
              onTabSelected: (index) => appState.setTab(index),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCaregiverSessionNotice(BuildContext context) {
    final switched = appState.session.switchedProfile!;
    return Container(
      width: double.infinity,
      color: BioLensColors.caregiverBannerBg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(
            Icons.supervisor_account_rounded,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Managing: ${switched.name} (${switched.relationship})',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          InkWell(
            onTap: () => appState.session.switchBackToSelf(),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Exit',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
