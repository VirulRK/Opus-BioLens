import 'biomarker_model.dart';

class LabReportModel {
  final String id;
  final String? profileId;
  final String title;
  final String labName;
  final String date;
  final String source;
  final int abnormalCount;
  final int totalBiomarkers;
  final List<BiomarkerData> biomarkers;
  final List<String> aiSummaryBullets;
  final bool isProcessing;
  final bool isAiAnalyzed;
  final bool hasAiAnalysisFailed;

  const LabReportModel({
    required this.id,
    this.profileId,
    required this.title,
    required this.labName,
    required this.date,
    required this.source,
    required this.abnormalCount,
    required this.totalBiomarkers,
    required this.biomarkers,
    required this.aiSummaryBullets,
    this.isProcessing = false,
    this.isAiAnalyzed = true,
    this.hasAiAnalysisFailed = false,
  });

  bool get isLabDelivered => source == 'Lab Delivered';

  LabReportModel copyWith({
    String? id,
    String? profileId,
    String? title,
    String? labName,
    String? date,
    String? source,
    int? abnormalCount,
    int? totalBiomarkers,
    List<BiomarkerData>? biomarkers,
    List<String>? aiSummaryBullets,
    bool? isProcessing,
    bool? isAiAnalyzed,
    bool? hasAiAnalysisFailed,
  }) {
    return LabReportModel(
      id: id ?? this.id,
      profileId: profileId ?? this.profileId,
      title: title ?? this.title,
      labName: labName ?? this.labName,
      date: date ?? this.date,
      source: source ?? this.source,
      abnormalCount: abnormalCount ?? this.abnormalCount,
      totalBiomarkers: totalBiomarkers ?? this.totalBiomarkers,
      biomarkers: biomarkers ?? this.biomarkers,
      aiSummaryBullets: aiSummaryBullets ?? this.aiSummaryBullets,
      isProcessing: isProcessing ?? this.isProcessing,
      isAiAnalyzed: isAiAnalyzed ?? this.isAiAnalyzed,
      hasAiAnalysisFailed: hasAiAnalysisFailed ?? this.hasAiAnalysisFailed,
    );
  }

  /// Parses both Flutter camelCase JSON and FastAPI/MongoDB snake_case JSON.
  factory LabReportModel.fromJson(Map<String, dynamic> json) {
    final biomarkersList = (json['biomarkers'] as List<dynamic>? ?? const [])
        .map((e) => BiomarkerData.fromJson(e as Map<String, dynamic>))
        .toList();

    final labOrigin = json['lab_origin'] as Map<String, dynamic>?;
    final analysis = json['analysis'] as Map<String, dynamic>?;
    final nestedAnalysis = analysis?['analysis'] as Map<String, dynamic>?;

    final rawBullets =
        (json['aiSummaryBullets'] as List<dynamic>?) ??
        (analysis?['summary_bullets'] as List<dynamic>?) ??
        (nestedAnalysis?['personalized_suggestions'] as List<dynamic>?) ??
        const [];
    final bullets = rawBullets.map((e) => e.toString()).toList();
    if (bullets.isEmpty && nestedAnalysis?['summary'] is String) {
      bullets.add(nestedAnalysis!['summary'] as String);
    }

    final resolvedAbnormal =
        (json['abnormalCount'] as int?) ??
        (json['abnormal_count'] as int?) ??
        biomarkersList.where((b) => b.isHigh || b.isLow).length;

    return LabReportModel(
      id: (json['id'] as String?) ?? (json['_id']?.toString()) ?? '',
      profileId:
          (json['profileId'] as String?) ?? (json['profile_id'] as String?),
      title:
          (json['title'] as String?) ??
          (json['report_type'] as String?) ??
          'Laboratory Report',
      labName:
          (json['labName'] as String?) ??
          (labOrigin?['lab_name'] as String?) ??
          'Laboratory',
      date: (json['date'] as String?) ?? (json['test_date'] as String?) ?? '',
      source: json['source'] as String? ?? 'Manual Upload',
      abnormalCount: resolvedAbnormal,
      totalBiomarkers:
          (json['totalBiomarkers'] as int?) ??
          (json['total_biomarkers'] as int?) ??
          biomarkersList.length,
      biomarkers: biomarkersList,
      aiSummaryBullets: bullets,
      isProcessing:
          (json['isProcessing'] as bool?) ??
          (json['is_processing'] as bool?) ??
          false,
      isAiAnalyzed:
          (json['isAiAnalyzed'] as bool?) ??
          (json['is_ai_analyzed'] as bool?) ??
          (analysis != null),
      hasAiAnalysisFailed:
          (json['hasAiAnalysisFailed'] as bool?) ??
          (json['has_ai_analysis_failed'] as bool?) ??
          false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    if (profileId != null) 'profile_id': profileId,
    'title': title,
    'labName': labName,
    'date': date,
    'source': source,
    'abnormalCount': abnormalCount,
    'totalBiomarkers': totalBiomarkers,
    'biomarkers': biomarkers.map((b) => b.toJson()).toList(),
    'aiSummaryBullets': aiSummaryBullets,
    'isProcessing': isProcessing,
    'isAiAnalyzed': isAiAnalyzed,
    'hasAiAnalysisFailed': hasAiAnalysisFailed,
  };
}
