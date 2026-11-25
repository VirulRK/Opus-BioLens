class DoctorSharePassModel {
  final String id;
  final String token;
  final int reportsCount;
  final String expiryText;
  final String timeRemaining;
  final bool isRevoked;
  final String shortUrl;
  final String otp;
  final List<String> reportTitles;

  const DoctorSharePassModel({
    required this.id,
    required this.token,
    required this.reportsCount,
    required this.expiryText,
    required this.timeRemaining,
    this.isRevoked = false,
    this.shortUrl = 'biolens.lk/dr/BL-84A',
    this.otp = 'BL84-K9X2',
    this.reportTitles = const [
      'Comprehensive Metabolic & Lipid Panel',
      'Fasting Blood Glucose & Full Blood Count',
    ],
  });

  String get duration => expiryText.replaceFirst('Expires in ', '').trim();

  DoctorSharePassModel copyWith({
    String? id,
    String? token,
    int? reportsCount,
    String? expiryText,
    String? timeRemaining,
    bool? isRevoked,
    String? shortUrl,
    String? otp,
    List<String>? reportTitles,
  }) {
    return DoctorSharePassModel(
      id: id ?? this.id,
      token: token ?? this.token,
      reportsCount: reportsCount ?? this.reportsCount,
      expiryText: expiryText ?? this.expiryText,
      timeRemaining: timeRemaining ?? this.timeRemaining,
      isRevoked: isRevoked ?? this.isRevoked,
      shortUrl: shortUrl ?? this.shortUrl,
      otp: otp ?? this.otp,
      reportTitles: reportTitles ?? this.reportTitles,
    );
  }

  factory DoctorSharePassModel.fromJson(Map<String, dynamic> json) {
    return DoctorSharePassModel(
      id: json['id'] as String? ?? '',
      token: json['token'] as String? ?? '',
      reportsCount: json['reportsCount'] as int? ?? 0,
      expiryText: json['expiryText'] as String? ?? '',
      timeRemaining: json['timeRemaining'] as String? ?? '',
      isRevoked: json['isRevoked'] as bool? ?? false,
      shortUrl: json['shortUrl'] as String? ?? 'biolens.lk/dr/BL-84A',
      otp: json['otp'] as String? ?? 'BL84-K9X2',
      reportTitles: (json['reportTitles'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'token': token,
    'reportsCount': reportsCount,
    'expiryText': expiryText,
    'timeRemaining': timeRemaining,
    'isRevoked': isRevoked,
    'shortUrl': shortUrl,
    'otp': otp,
    'reportTitles': reportTitles,
  };
}
