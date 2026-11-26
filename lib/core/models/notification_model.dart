enum NotificationIconType {
  labReport,
  aiAnalysis,
  familyRequest,
  doctorQr,
  inviteSent,
  caregiverRequest,
}

class NotificationItemModel {
  final String id;
  final NotificationIconType iconType;
  final String title;
  final String subtitle;
  final String time;
  final bool isRead;

  const NotificationItemModel({
    required this.id,
    required this.iconType,
    required this.title,
    required this.subtitle,
    required this.time,
    this.isRead = false,
  });

  NotificationItemModel copyWith({
    String? id,
    NotificationIconType? iconType,
    String? title,
    String? subtitle,
    String? time,
    bool? isRead,
  }) {
    return NotificationItemModel(
      id: id ?? this.id,
      iconType: iconType ?? this.iconType,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      time: time ?? this.time,
      isRead: isRead ?? this.isRead,
    );
  }

  factory NotificationItemModel.fromJson(Map<String, dynamic> json) {
    return NotificationItemModel(
      id: json['id'] as String? ?? '',
      iconType: NotificationIconType.values.firstWhere(
        (t) => t.name == json['iconType'],
        orElse: () => NotificationIconType.labReport,
      ),
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      time: json['time'] as String? ?? 'Just now',
      isRead: json['isRead'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'iconType': iconType.name,
    'title': title,
    'subtitle': subtitle,
    'time': time,
    'isRead': isRead,
  };
}
