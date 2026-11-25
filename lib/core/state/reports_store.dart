import 'package:flutter/foundation.dart';

import '../models/lab_report_model.dart';
import '../repositories/reports_repository_contract.dart';

/// Shared reactive lab reports store in lib/core/state/ so Home, Reports,
/// Chat, and Doctor Share read reports with zero cross-feature imports.
class ReportsStore extends ChangeNotifier {
  final ReportsRepositoryContract _repository;
  final List<LabReportModel> _reports;
  bool _isAnalyzing = false;
  String? _lastError;

  ReportsStore(this._repository)
    : _reports = List<LabReportModel>.from(_repository.loadInitialReports());

  List<LabReportModel> get reports => List.unmodifiable(_reports);
  bool get isAnalyzing => _isAnalyzing;
  String? get lastError => _lastError;

  void addReport(LabReportModel report) {
    _reports.insert(0, report);
    notifyListeners();
  }

  void removeReport(String id) {
    _reports.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  void updateReportProcessing(
    String id, {
    required bool isProcessing,
    bool isAiAnalyzed = true,
    bool hasAiAnalysisFailed = false,
  }) {
    final index = _reports.indexWhere((r) => r.id == id);
    if (index != -1) {
      _reports[index] = _reports[index].copyWith(
        isProcessing: isProcessing,
        isAiAnalyzed: isAiAnalyzed,
        hasAiAnalysisFailed: hasAiAnalysisFailed,
      );
      notifyListeners();
    }
  }

  /// Triggers backend-routed AI OCR/biomarker analysis for an uploaded report.
  Future<void> analyzeReportWithAi({
    required String reportId,
    required String filePath,
  }) async {
    _isAnalyzing = true;
    _lastError = null;
    updateReportProcessing(
      reportId,
      isProcessing: true,
      isAiAnalyzed: false,
      hasAiAnalysisFailed: false,
    );
    try {
      final result = await _repository.analyzeReport(
        reportId: reportId,
        filePath: filePath,
      );
      final idx = _reports.indexWhere((r) => r.id == reportId);
      if (idx != -1) {
        _reports[idx] = _reports[idx].copyWith(
          isProcessing: false,
          isAiAnalyzed: result.success,
          hasAiAnalysisFailed: !result.success,
          biomarkers: result.extractedBiomarkers.isNotEmpty
              ? result.extractedBiomarkers
              : _reports[idx].biomarkers,
          aiSummaryBullets: result.summaryBullets.isNotEmpty
              ? result.summaryBullets
              : _reports[idx].aiSummaryBullets,
        );
      }
    } catch (e) {
      _lastError = e.toString();
      updateReportProcessing(
        reportId,
        isProcessing: false,
        isAiAnalyzed: false,
        hasAiAnalysisFailed: true,
      );
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }
}
