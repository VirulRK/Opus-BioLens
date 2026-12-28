class HealthGoalModel {
  final String biomarkerName;
  final double startValue;
  final double currentValue;
  final double targetValue;
  final String targetDate;
  final String unit;

  const HealthGoalModel({
    required this.biomarkerName,
    required this.startValue,
    required this.currentValue,
    required this.targetValue,
    required this.targetDate,
    required this.unit,
  });

  /// Signed directional progress from [startValue] toward [targetValue].
  /// Moving away from the target clamps safely to `0.0` rather than reporting
  /// false positive progress.
  double get progressFraction {
    final totalDelta = targetValue - startValue;
    if (totalDelta == 0) return 1.0;
    final achievedDelta = currentValue - startValue;
    return (achievedDelta / totalDelta).clamp(0.0, 1.0);
  }

  int get progressPercent => (progressFraction * 100).round();

  HealthGoalModel copyWith({
    String? biomarkerName,
    double? startValue,
    double? currentValue,
    double? targetValue,
    String? targetDate,
    String? unit,
  }) {
    return HealthGoalModel(
      biomarkerName: biomarkerName ?? this.biomarkerName,
      startValue: startValue ?? this.startValue,
      currentValue: currentValue ?? this.currentValue,
      targetValue: targetValue ?? this.targetValue,
      targetDate: targetDate ?? this.targetDate,
      unit: unit ?? this.unit,
    );
  }

  factory HealthGoalModel.fromJson(Map<String, dynamic> json) {
    return HealthGoalModel(
      biomarkerName: json['biomarkerName'] as String? ?? '',
      startValue: (json['startValue'] as num?)?.toDouble() ?? 0.0,
      currentValue: (json['currentValue'] as num?)?.toDouble() ?? 0.0,
      targetValue: (json['targetValue'] as num?)?.toDouble() ?? 0.0,
      targetDate: json['targetDate'] as String? ?? '',
      unit: json['unit'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'biomarkerName': biomarkerName,
    'startValue': startValue,
    'currentValue': currentValue,
    'targetValue': targetValue,
    'targetDate': targetDate,
    'unit': unit,
  };
}
