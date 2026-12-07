class SupportTicketModel {
  final String id;
  final String subject;
  final String query;
  final bool isResolved;
  final String? adminReply;
  final int? userRating;

  const SupportTicketModel({
    required this.id,
    required this.subject,
    required this.query,
    this.isResolved = true,
    this.adminReply,
    this.userRating,
  });

  SupportTicketModel copyWith({
    String? id,
    String? subject,
    String? query,
    bool? isResolved,
    String? adminReply,
    int? userRating,
  }) {
    return SupportTicketModel(
      id: id ?? this.id,
      subject: subject ?? this.subject,
      query: query ?? this.query,
      isResolved: isResolved ?? this.isResolved,
      adminReply: adminReply ?? this.adminReply,
      userRating: userRating ?? this.userRating,
    );
  }

  factory SupportTicketModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketModel(
      id: json['id'] as String? ?? '',
      subject: json['subject'] as String? ?? '',
      query: json['query'] as String? ?? '',
      isResolved: json['isResolved'] as bool? ?? true,
      adminReply: json['adminReply'] as String?,
      userRating: json['userRating'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'subject': subject,
    'query': query,
    'isResolved': isResolved,
    'adminReply': adminReply,
    'userRating': userRating,
  };
}
