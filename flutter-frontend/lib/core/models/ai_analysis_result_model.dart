import 'biomarker_model.dart';

class AiReportAnalysisResponse {
  final String reportId;
  final bool success;
  final List<BiomarkerData> extractedBiomarkers;
  final List<String> summaryBullets;
  final String? errorMessage;

  const AiReportAnalysisResponse({
    required this.reportId,
    required this.success,
    this.extractedBiomarkers = const [],
    this.summaryBullets = const [],
    this.errorMessage,
  });

  factory AiReportAnalysisResponse.fromJson(Map<String, dynamic> json) {
    return AiReportAnalysisResponse(
      reportId: json['reportId'] as String? ?? '',
      success: json['success'] as bool? ?? false,
      extractedBiomarkers:
          (json['extractedBiomarkers'] as List<dynamic>? ?? const [])
              .map((e) => BiomarkerData.fromJson(e as Map<String, dynamic>))
              .toList(),
      summaryBullets: (json['summaryBullets'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      errorMessage: json['errorMessage'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'reportId': reportId,
    'success': success,
    'extractedBiomarkers': extractedBiomarkers.map((b) => b.toJson()).toList(),
    'summaryBullets': summaryBullets,
    'errorMessage': errorMessage,
  };
}

class AiChatResponse {
  final String replyText;
  final List<String> comparisonBullets;
  final String? mealTip;
  final bool hasDisclaimer;

  const AiChatResponse({
    required this.replyText,
    this.comparisonBullets = const [],
    this.mealTip,
    this.hasDisclaimer = true,
  });

  factory AiChatResponse.fromJson(Map<String, dynamic> json) {
    return AiChatResponse(
      replyText: json['replyText'] as String? ?? '',
      comparisonBullets:
          (json['comparisonBullets'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(),
      mealTip: json['mealTip'] as String?,
      hasDisclaimer: json['hasDisclaimer'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'replyText': replyText,
    'comparisonBullets': comparisonBullets,
    'mealTip': mealTip,
    'hasDisclaimer': hasDisclaimer,
  };
}
