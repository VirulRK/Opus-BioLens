import 'package:biolens/core/models/health_goal_model.dart';

abstract interface class HomeRepository {
  List<HealthGoalModel> loadInitialGoals();
  List<String> loadInitialPinnedBiomarkers();
  List<String> loadInitialTrajectoryBiomarkers();
}

class MockHomeRepository implements HomeRepository {
  const MockHomeRepository();

  @override
  List<HealthGoalModel> loadInitialGoals() => const [
    HealthGoalModel(
      biomarkerName: 'Fasting Blood Glucose',
      startValue: 126.0,
      currentValue: 115.0,
      targetValue: 99.0,
      targetDate: 'Dec 2026',
      unit: 'mg/dL',
    ),
  ];

  @override
  List<String> loadInitialPinnedBiomarkers() => const [
    'Fasting Glucose',
    'LDL Cholesterol',
    'Hemoglobin (Hb)',
    '25-OH Vitamin D',
  ];

  @override
  List<String> loadInitialTrajectoryBiomarkers() => const [
    'Fasting Blood Glucose',
    'LDL Cholesterol',
    'Hemoglobin',
    '25-OH Vitamin D',
  ];
}
