import 'package:flutter/foundation.dart';
import 'package:biolens/core/models/health_goal_model.dart';
import 'package:biolens/core/models/lab_report_model.dart';

import '../data/home_repository.dart';

class HomeState extends ChangeNotifier {
  final List<HealthGoalModel> _goals;
  final List<String> _homePinnedBiomarkers;
  final List<String> _trajectoryBiomarkers;
  final Map<String, List<String>> _trajectoryBiomarkerReports = {};
  late String _selectedPinnedBiomarker;

  HomeState(HomeRepository repository)
    : _goals = List<HealthGoalModel>.from(repository.loadInitialGoals()),
      _homePinnedBiomarkers = List<String>.from(
        repository.loadInitialPinnedBiomarkers(),
      ),
      _trajectoryBiomarkers = List<String>.from(
        repository.loadInitialTrajectoryBiomarkers(),
      ) {
    _selectedPinnedBiomarker = _trajectoryBiomarkers.isNotEmpty
        ? _trajectoryBiomarkers.first
        : 'Fasting Blood Glucose';
  }

  List<HealthGoalModel> get goals => List.unmodifiable(_goals);

  HealthGoalModel get goal => _goals.isNotEmpty
      ? _goals.first
      : const HealthGoalModel(
          biomarkerName: 'Fasting Blood Glucose',
          startValue: 126.0,
          currentValue: 115.0,
          targetValue: 99.0,
          targetDate: 'Dec 2026',
          unit: 'mg/dL',
        );

  List<String> get homePinnedBiomarkers =>
      List.unmodifiable(_homePinnedBiomarkers);
  String get selectedPinnedBiomarker => _selectedPinnedBiomarker;
  List<String> get trajectoryBiomarkers =>
      List.unmodifiable(_trajectoryBiomarkers);

  bool isHomeBiomarkerPinned(String name) =>
      _homePinnedBiomarkers.contains(name);

  void updateGoal(double targetVal, String targetDate) {
    if (_goals.isNotEmpty) {
      _goals[0] = _goals.first.copyWith(
        targetValue: targetVal,
        targetDate: targetDate,
      );
    }
    notifyListeners();
  }

  void addOrUpdateGoal(HealthGoalModel newGoal) {
    final idx = _goals.indexWhere(
      (g) =>
          g.biomarkerName.toLowerCase() == newGoal.biomarkerName.toLowerCase(),
    );
    if (idx != -1) {
      _goals[idx] = newGoal;
    } else {
      _goals.add(newGoal);
    }
    notifyListeners();
  }

  void removeGoal(String biomarkerName) {
    _goals.removeWhere(
      (g) => g.biomarkerName.toLowerCase() == biomarkerName.toLowerCase(),
    );
    notifyListeners();
  }

  void toggleHomeBiomarkerPinned(String name) {
    if (_homePinnedBiomarkers.contains(name)) {
      if (_homePinnedBiomarkers.length > 1) {
        _homePinnedBiomarkers.remove(name);
      }
    } else {
      _homePinnedBiomarkers.add(name);
    }
    notifyListeners();
  }

  void removeHomePinnedBiomarker(String name) {
    if (_homePinnedBiomarkers.length > 1) {
      _homePinnedBiomarkers.remove(name);
      notifyListeners();
    }
  }

  void setPinnedBiomarker(String name) {
    _selectedPinnedBiomarker = name;
    notifyListeners();
  }

  List<String> getTrajectoryReportsFor(
    String biomarker,
    List<LabReportModel> allReports,
  ) {
    return _trajectoryBiomarkerReports[biomarker] ??
        allReports.map((r) => r.id).toList();
  }

  void setTrajectoryReportsFor(String biomarker, List<String> reportIds) {
    _trajectoryBiomarkerReports[biomarker] = reportIds;
    notifyListeners();
  }

  void addTrajectoryBiomarker(String name) {
    if (!_trajectoryBiomarkers.contains(name)) {
      _trajectoryBiomarkers.add(name);
      _selectedPinnedBiomarker = name;
      notifyListeners();
    }
  }

  void removeTrajectoryBiomarker(String name) {
    if (_trajectoryBiomarkers.length > 1) {
      _trajectoryBiomarkers.remove(name);
      if (_selectedPinnedBiomarker == name) {
        _selectedPinnedBiomarker = _trajectoryBiomarkers.first;
      }
      notifyListeners();
    }
  }
}
