class BiomarkerData {
  final String name;
  final double value;
  final String unit;
  final double refMin;
  final double refMax;
  final String refIntervalText;
  final bool isHigh;
  final bool isLow;

  const BiomarkerData({
    required this.name,
    required this.value,
    required this.unit,
    required this.refMin,
    required this.refMax,
    required this.refIntervalText,
    this.isHigh = false,
    this.isLow = false,
  });

  bool get isNormal => !isHigh && !isLow;

  BiomarkerData copyWith({
    String? name,
    double? value,
    String? unit,
    double? refMin,
    double? refMax,
    String? refIntervalText,
    bool? isHigh,
    bool? isLow,
  }) {
    return BiomarkerData(
      name: name ?? this.name,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      refMin: refMin ?? this.refMin,
      refMax: refMax ?? this.refMax,
      refIntervalText: refIntervalText ?? this.refIntervalText,
      isHigh: isHigh ?? this.isHigh,
      isLow: isLow ?? this.isLow,
    );
  }

  factory BiomarkerData.fromJson(Map<String, dynamic> json) {
    return BiomarkerData(
      name: json['name'] as String? ?? '',
      value: (json['value'] as num?)?.toDouble() ?? 0.0,
      unit: json['unit'] as String? ?? '',
      refMin: (json['refMin'] as num?)?.toDouble() ?? 0.0,
      refMax: (json['refMax'] as num?)?.toDouble() ?? 0.0,
      refIntervalText: json['refIntervalText'] as String? ?? '',
      isHigh: json['isHigh'] as bool? ?? false,
      isLow: json['isLow'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'value': value,
    'unit': unit,
    'refMin': refMin,
    'refMax': refMax,
    'refIntervalText': refIntervalText,
    'isHigh': isHigh,
    'isLow': isLow,
  };
}

class HistoricalTrendPoint {
  final String label;
  final double value;
  final String date;

  const HistoricalTrendPoint({
    required this.label,
    required this.value,
    required this.date,
  });

  HistoricalTrendPoint copyWith({String? label, double? value, String? date}) {
    return HistoricalTrendPoint(
      label: label ?? this.label,
      value: value ?? this.value,
      date: date ?? this.date,
    );
  }

  factory HistoricalTrendPoint.fromJson(Map<String, dynamic> json) {
    return HistoricalTrendPoint(
      label: json['label'] as String? ?? '',
      value: (json['value'] as num?)?.toDouble() ?? 0.0,
      date: json['date'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'label': label,
    'value': value,
    'date': date,
  };
}
