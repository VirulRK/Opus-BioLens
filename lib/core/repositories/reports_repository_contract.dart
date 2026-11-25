import '../models/ai_analysis_result_model.dart';
import '../models/lab_report_model.dart';

/// Shared abstract contract for lab reports so core/state/reports_store.dart
/// can operate without importing lib/features/reports/.
abstract interface class ReportsRepositoryContract {
  List<LabReportModel> loadInitialReports();
  Future<AiReportAnalysisResponse> analyzeReport({
    required String reportId,
    required String filePath,
  });
}
