import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/swipe_reveal_remove.dart';

class NotificationsModalSheet extends StatefulWidget {
  final BioLensAppState appState;

  const NotificationsModalSheet({super.key, required this.appState});

  static void show(BuildContext context, BioLensAppState appState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => NotificationsModalSheet(appState: appState),
    );
  }

  @override
  State<NotificationsModalSheet> createState() =>
      _NotificationsModalSheetState();
}

class _NotificationsModalSheetState extends State<NotificationsModalSheet> {
  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final notifications = state.notificationState.notifications;
    final hasUnread = state.notificationState.hasUnreadNotifications;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: BioLensShapes.subtleGreenHalo,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.viewPaddingOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: BioLensColors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Header with Title & Read All Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      color: BioLensColors.forest,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Notifications",
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    if (hasUnread) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: ShapeDecoration(
                          color: BioLensColors.mint,
                          shape: BioLensShapes.superellipse(radius: 10),
                        ),
                        child: Text(
                          "${state.notificationState.unreadNotificationsCount} new",
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.forest,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              Row(
                children: [
                  if (hasUnread)
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          state.notificationState.markAllNotificationsAsRead();
                        });
                      },
                      icon: const Icon(
                        Icons.done_all_rounded,
                        size: 16,
                        color: BioLensColors.forest,
                      ),
                      label: const Text(
                        "Read All",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.forest,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 22,
                      color: BioLensColors.textMuted,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),

          const Text(
            "Swipe right on any notification to remove it.",
            style: TextStyle(
              fontSize: 12.5,
              color: BioLensColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),

          // Notifications List
          if (notifications.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  "No notifications at this time.",
                  style: TextStyle(
                    fontSize: 15,
                    color: BioLensColors.textMuted,
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  final notif = notifications[index];
                  return SwipeRevealRemoveWidget(
                    key: ValueKey(notif.id),
                    confirmTitle: "Delete Notification",
                    confirmMessage: "Do you want to dismiss this notification?",
                    onRemove: () {
                      setState(() {
                        state.notificationState.removeNotification(notif.id);
                      });
                    },
                    child: _buildNotificationItem(notif),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(NotificationItemModel notif) {
    final bool isUnread = !notif.isRead;

    return InkWell(
      onTap: () {
        if (isUnread) {
          setState(() {
            widget.appState.notificationState.markNotificationAsRead(notif.id);
          });
        }
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BioLensShapes.decoration(
          color: isUnread ? BioLensColors.surfaceSelected : Colors.white,
          radius: 20,
          borderColor: isUnread
              ? BioLensColors.forest.withValues(alpha: 0.35)
              : BioLensColors.border,
          borderWidth: isUnread ? 1.5 : 1.2,
          shadows: BioLensShapes.subtleGreenHalo,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isUnread
                        ? BioLensColors.mint
                        : BioLensColors.borderLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _resolveNotificationIcon(notif.iconType),
                    color: _resolveNotificationColor(notif.iconType),
                    size: 22,
                  ),
                ),
                if (isUnread)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: BioLensColors.forest,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          notif.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: isUnread
                                ? FontWeight.w900
                                : FontWeight.w700,
                            color: isUnread
                                ? BioLensColors.forest
                                : BioLensColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        notif.time,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isUnread
                              ? BioLensColors.forest
                              : BioLensColors.textMuted,
                          fontWeight: isUnread
                              ? FontWeight.w800
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    notif.subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: isUnread
                          ? BioLensColors.textPrimary
                          : BioLensColors.textSecondary,
                      fontWeight: isUnread ? FontWeight.w600 : FontWeight.w400,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _resolveNotificationIcon(NotificationIconType type) {
    switch (type) {
      case NotificationIconType.labReport:
        return Icons.local_hospital_outlined;
      case NotificationIconType.aiAnalysis:
        return Icons.auto_awesome;
      case NotificationIconType.familyRequest:
        return Icons.person_add_alt_1_outlined;
      case NotificationIconType.doctorQr:
        return Icons.qr_code_scanner_rounded;
      case NotificationIconType.inviteSent:
        return Icons.outgoing_mail;
      case NotificationIconType.caregiverRequest:
        return Icons.health_and_safety_outlined;
    }
  }

  Color _resolveNotificationColor(NotificationIconType type) {
    switch (type) {
      case NotificationIconType.labReport:
      case NotificationIconType.doctorQr:
      case NotificationIconType.inviteSent:
      case NotificationIconType.caregiverRequest:
        return BioLensColors.forest;
      case NotificationIconType.aiAnalysis:
        return BioLensColors.emerald;
      case NotificationIconType.familyRequest:
        return BioLensColors.warning;
    }
  }
}
