import 'package:biolens/core/models/ai_analysis_result_model.dart';
import 'package:biolens/core/models/biomarker_model.dart';
import 'package:biolens/core/models/lab_report_model.dart';
import 'package:biolens/core/network/ai_analysis_service.dart';
import 'package:biolens/core/repositories/reports_repository_contract.dart';

class MockReportsRepository implements ReportsRepositoryContract {
  final AiAnalysisService aiService;

  const MockReportsRepository({this.aiService = const MockAiAnalysisService()});

  @override
  List<LabReportModel> loadInitialReports() => const [
    LabReportModel(
      id: 'REP-01',
      title: 'Comprehensive Metabolic & Lipid Panel',
      labName: 'Asiri Health Laboratories',
      date: '26 OCT 2026',
      source: 'Lab Delivered',
      abnormalCount: 2,
      totalBiomarkers: 6,
      isAiAnalyzed: true,
      hasAiAnalysisFailed: false,
      aiSummaryBullets: [
        'Most of your organ function and blood count markers are healthy and within the laboratory reference intervals.',
        'Your Fasting Blood Glucose (115 mg/dL) and LDL Cholesterol (142 mg/dL) are moderately above the standard reference range.',
        'Compared with your August report, Fasting Glucose shows a gradual upward trend.',
      ],
      biomarkers: [
        BiomarkerData(
          name: 'Fasting Glucose',
          value: 115,
          unit: 'mg/dL',
          refMin: 70,
          refMax: 99,
          refIntervalText: '70 - 99',
          isHigh: true,
        ),
        BiomarkerData(
          name: 'LDL Cholesterol',
          value: 142,
          unit: 'mg/dL',
          refMin: 0,
          refMax: 129,
          refIntervalText: '0 - 129',
          isHigh: true,
        ),
        BiomarkerData(
          name: 'HDL Cholesterol',
          value: 52,
          unit: 'mg/dL',
          refMin: 40,
          refMax: 90,
          refIntervalText: '40 - 90',
        ),
        BiomarkerData(
          name: 'Triglycerides',
          value: 128,
          unit: 'mg/dL',
          refMin: 40,
          refMax: 149,
          refIntervalText: '40 - 149',
        ),
        BiomarkerData(
          name: 'Hemoglobin (Hb)',
          value: 14.8,
          unit: 'g/dL',
          refMin: 13.5,
          refMax: 17.5,
          refIntervalText: '13.5 - 17.5',
        ),
        BiomarkerData(
          name: '25-OH Vitamin D',
          value: 34,
          unit: 'ng/mL',
          refMin: 30,
          refMax: 100,
          refIntervalText: '30 - 100',
        ),
      ],
    ),
    LabReportModel(
      id: 'REP-02',
      title: 'Fasting Blood Glucose & Full Blood Count',
      labName: 'Nawaloka Metropolis Laboratory',
      date: '23 OCT 2026',
      source: 'Manual Upload',
      abnormalCount: 1,
      totalBiomarkers: 4,
      isAiAnalyzed: true,
      hasAiAnalysisFailed: false,
      aiSummaryBullets: [
        'Fasting blood glucose measured at 108 mg/dL, slightly elevated compared to normal baseline.',
        'Platelet and red cell indices are completely healthy.',
      ],
      biomarkers: [
        BiomarkerData(
          name: 'Fasting Glucose',
          value: 108,
          unit: 'mg/dL',
          refMin: 70,
          refMax: 99,
          refIntervalText: '70 - 99',
          isHigh: true,
        ),
        BiomarkerData(
          name: 'Hemoglobin (Hb)',
          value: 14.6,
          unit: 'g/dL',
          refMin: 13.5,
          refMax: 17.5,
          refIntervalText: '13.5 - 17.5',
        ),
      ],
    ),
    LabReportModel(
      id: 'REP-03',
      title: 'Cardiac Risk Biomarker Assessment',
      labName: 'Lanka Hospitals Diagnostics',
      date: '14 SEP 2026',
      source: 'Lab Delivered',
      abnormalCount: 0,
      totalBiomarkers: 3,
      isAiAnalyzed: true,
      hasAiAnalysisFailed: false,
      aiSummaryBullets: [
        'High-sensitivity CRP and homocysteine levels are optimal.',
      ],
      biomarkers: [
        BiomarkerData(
          name: 'hs-CRP',
          value: 1.1,
          unit: 'mg/L',
          refMin: 0.0,
          refMax: 3.0,
          refIntervalText: '0.0 - 3.0',
        ),
      ],
    ),
    LabReportModel(
      id: 'REP-04',
      title: 'Routine Thyroid & Liver Function Panel',
      labName: 'Durdans Hospital Laboratory',
      date: '18 JUN 2026',
      source: 'Lab Delivered',
      abnormalCount: 0,
      totalBiomarkers: 5,
      isAiAnalyzed: true,
      hasAiAnalysisFailed: false,
      aiSummaryBullets: [
        'All 5 biomarkers within normal laboratory thresholds.',
        'Thyroid stimulating hormone (TSH) and liver enzymes show optimal stability.',
      ],
      biomarkers: [
        BiomarkerData(
          name: 'TSH',
          value: 2.1,
          unit: 'uIU/mL',
          refMin: 0.4,
          refMax: 4.2,
          refIntervalText: '0.4 - 4.2',
        ),
        BiomarkerData(
          name: 'ALT (SGPT)',
          value: 28,
          unit: 'U/L',
          refMin: 7,
          refMax: 56,
          refIntervalText: '7 - 56',
        ),
      ],
    ),
    LabReportModel(
      id: 'REP-05',
      title: 'Handwritten Clinical Notes & Referral',
      labName: 'General Hospital Diagnostics',
      date: '02 MAY 2026',
      source: 'Manual Upload',
      abnormalCount: 0,
      totalBiomarkers: 0,
      isAiAnalyzed: false,
      hasAiAnalysisFailed: true,
      aiSummaryBullets: [
        'AI OCR parsing failed due to low contrast, heavy handwriting blur, or non-standard format.',
        'Please re-upload a clear high-resolution digital copy or certified PDF.',
      ],
      biomarkers: [],
    ),
  ];

  @override
  Future<AiReportAnalysisResponse> analyzeReport({
    required String reportId,
    required String filePath,
  }) {
    return aiService.analyzeLabReport(reportId: reportId, filePath: filePath);
  }
}
