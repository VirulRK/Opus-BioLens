import 'biomarker_model.dart';

class LabReportModel {
  final String id;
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

  factory LabReportModel.fromJson(Map<String, dynamic> json) {
    return LabReportModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      labName: json['labName'] as String? ?? '',
      date: json['date'] as String? ?? '',
      source: json['source'] as String? ?? 'Manual Upload',
      abnormalCount: json['abnormalCount'] as int? ?? 0,
      totalBiomarkers: json['totalBiomarkers'] as int? ?? 0,
      biomarkers: (json['biomarkers'] as List<dynamic>? ?? const [])
          .map((e) => BiomarkerData.fromJson(e as Map<String, dynamic>))
          .toList(),
      aiSummaryBullets: (json['aiSummaryBullets'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      isProcessing: json['isProcessing'] as bool? ?? false,
      isAiAnalyzed: json['isAiAnalyzed'] as bool? ?? true,
      hasAiAnalysisFailed: json['hasAiAnalysisFailed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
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
