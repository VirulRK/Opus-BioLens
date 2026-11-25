import 'package:flutter/foundation.dart';

import '../models/notification_model.dart';

/// Shared reactive notifications store in lib/core/state/.
class NotificationState extends ChangeNotifier {
  final List<NotificationItemModel> _notifications = [
    const NotificationItemModel(
      id: 'NOTIF-01',
      iconType: NotificationIconType.labReport,
      title: 'New Lab Report Received',
      subtitle: "Asiri Health delivered 'Comprehensive Metabolic Panel'.",
      time: '10 mins ago',
      isRead: false,
    ),
    const NotificationItemModel(
      id: 'NOTIF-02',
      iconType: NotificationIconType.aiAnalysis,
      title: 'AI Health Analysis Ready',
      subtitle: 'Plain-language summary & biomarker ranges are prepared.',
      time: '15 mins ago',
      isRead: false,
    ),
    const NotificationItemModel(
      id: 'NOTIF-03',
      iconType: NotificationIconType.familyRequest,
      title: 'Family Access Request',
      subtitle: 'Nimal Perera (Brother) requested Privileged Access.',
      time: '2 hours ago',
      isRead: true,
    ),
    const NotificationItemModel(
      id: 'NOTIF-04',
      iconType: NotificationIconType.doctorQr,
      title: 'Doctor QR Link Viewed',
      subtitle: 'Dr. Perera accessed Session #1 (Audit logged).',
      time: 'Yesterday',
      isRead: true,
    ),
  ];

  List<NotificationItemModel> get notifications =>
      List.unmodifiable(_notifications);
  bool get hasUnreadNotifications => _notifications.any((n) => !n.isRead);
  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;

  void addNotification(NotificationItemModel notification) {
    _notifications.insert(0, notification);
    notifyListeners();
  }

  void markAllNotificationsAsRead() {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    notifyListeners();
  }

  void markNotificationAsRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      notifyListeners();
    }
  }

  void removeNotification(String id) {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }
}
