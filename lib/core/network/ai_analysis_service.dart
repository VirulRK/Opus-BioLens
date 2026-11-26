import '../models/ai_analysis_result_model.dart';
import '../models/biomarker_model.dart';

/// Backend-routed AI analysis contract.
/// All AI prompts and lab report OCR/PII-anonymized analysis requests route through
/// your Azure FastAPI backend so AI API keys never ship inside the mobile client.
abstract interface class AiAnalysisService {
  Future<AiReportAnalysisResponse> analyzeLabReport({
    required String reportId,
    required String filePath,
  });

  Future<AiChatResponse> askAiChat({
    required String prompt,
    String? contextReport,
  });
}

class MockAiAnalysisService implements AiAnalysisService {
  const MockAiAnalysisService();

  @override
  Future<AiReportAnalysisResponse> analyzeLabReport({
    required String reportId,
    required String filePath,
  }) async {
    return AiReportAnalysisResponse(
      reportId: reportId,
      success: true,
      extractedBiomarkers: const [
        BiomarkerData(
          name: 'Fasting Glucose',
          value: 112,
          unit: 'mg/dL',
          refMin: 70,
          refMax: 99,
          refIntervalText: '70 - 99',
          isHigh: true,
        ),
      ],
      summaryBullets: const [
        'OCR extraction and PII anonymization completed cleanly.',
        'Fasting Glucose (112 mg/dL) is mildly elevated above the 70-99 mg/dL interval.',
      ],
    );
  }

  @override
  Future<AiChatResponse> askAiChat({
    required String prompt,
    String? contextReport,
  }) async {
    return const AiChatResponse(
      replyText: 'Based on your BioLens health records:',
      comparisonBullets: [
        'Your latest Fasting Blood Glucose (115 mg/dL) remains above the 99 mg/dL target.',
        'Consistent aerobic activity (30 min brisk walk) enhances insulin receptor sensitivity.',
      ],
      mealTip: 'Incorporate local cinnamon water, moringa leaves, and fresh vegetable curries cooked with tempered spices rather than thick coconut cream.',
      hasDisclaimer: true,
    );
  }
}
