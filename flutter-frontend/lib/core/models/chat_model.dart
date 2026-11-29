class ChatMessageModel {
  final bool isUser;
  final String text;
  final String? contextReport;
  final List<String>? comparisonBullets;
  final String? mealTip;
  final bool hasDisclaimer;

  const ChatMessageModel({
    required this.isUser,
    required this.text,
    this.contextReport,
    this.comparisonBullets,
    this.mealTip,
    this.hasDisclaimer = true,
  });

  ChatMessageModel copyWith({
    bool? isUser,
    String? text,
    String? contextReport,
    List<String>? comparisonBullets,
    String? mealTip,
    bool? hasDisclaimer,
  }) {
    return ChatMessageModel(
      isUser: isUser ?? this.isUser,
      text: text ?? this.text,
      contextReport: contextReport ?? this.contextReport,
      comparisonBullets: comparisonBullets ?? this.comparisonBullets,
      mealTip: mealTip ?? this.mealTip,
      hasDisclaimer: hasDisclaimer ?? this.hasDisclaimer,
    );
  }

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      isUser: json['isUser'] as bool? ?? false,
      text: json['text'] as String? ?? '',
      contextReport: json['contextReport'] as String?,
      comparisonBullets: (json['comparisonBullets'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      mealTip: json['mealTip'] as String?,
      hasDisclaimer: json['hasDisclaimer'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'isUser': isUser,
    'text': text,
    'contextReport': contextReport,
    'comparisonBullets': comparisonBullets,
    'mealTip': mealTip,
    'hasDisclaimer': hasDisclaimer,
  };
}
