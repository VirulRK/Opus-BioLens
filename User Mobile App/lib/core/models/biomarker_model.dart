/// Clinical range status for a single biomarker reading.
enum BiomarkerStatus {
  normal,
  high,
  low,
  unknown;

  static BiomarkerStatus fromString(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'normal':
        return BiomarkerStatus.normal;
      case 'high':
        return BiomarkerStatus.high;
      case 'low':
        return BiomarkerStatus.low;
      default:
        return BiomarkerStatus.unknown;
    }
  }
}

class BiomarkerData {
  final String? canonicalKey;
  final String? loincCode;
  final String name;
  final double value;
  final String unit;
  final double refMin;
  final double refMax;
  final String refIntervalText;
  final BiomarkerStatus status;

  const BiomarkerData({
    this.canonicalKey,
    this.loincCode,
    required this.name,
    required this.value,
    required this.unit,
    required this.refMin,
    required this.refMax,
    required this.refIntervalText,
    BiomarkerStatus? status,
    bool isHigh = false,
    bool isLow = false,
  }) : status =
           status ??
           (isHigh
               ? BiomarkerStatus.high
               : isLow
               ? BiomarkerStatus.low
               : BiomarkerStatus.normal);

  bool get isHigh => status == BiomarkerStatus.high;
  bool get isLow => status == BiomarkerStatus.low;
  bool get isNormal => status == BiomarkerStatus.normal;

  BiomarkerData copyWith({
    String? canonicalKey,
    String? loincCode,
    String? name,
    double? value,
    String? unit,
    double? refMin,
    double? refMax,
    String? refIntervalText,
    BiomarkerStatus? status,
    bool? isHigh,
    bool? isLow,
  }) {
    final resolvedStatus =
        status ??
        (isHigh == true
            ? BiomarkerStatus.high
            : isLow == true
            ? BiomarkerStatus.low
            : (isHigh == false && isLow == false)
            ? BiomarkerStatus.normal
            : this.status);
    return BiomarkerData(
      canonicalKey: canonicalKey ?? this.canonicalKey,
      loincCode: loincCode ?? this.loincCode,
      name: name ?? this.name,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      refMin: refMin ?? this.refMin,
      refMax: refMax ?? this.refMax,
      refIntervalText: refIntervalText ?? this.refIntervalText,
      status: resolvedStatus,
    );
  }

  /// Parses both Flutter camelCase JSON and FastAPI/MongoDB snake_case JSON.
  factory BiomarkerData.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String?;
    final highFlag =
        (json['isHigh'] as bool?) ?? (json['is_high'] as bool?) ?? false;
    final lowFlag =
        (json['isLow'] as bool?) ?? (json['is_low'] as bool?) ?? false;
    final parsedStatus = rawStatus != null
        ? BiomarkerStatus.fromString(rawStatus)
        : (highFlag
              ? BiomarkerStatus.high
              : lowFlag
              ? BiomarkerStatus.low
              : BiomarkerStatus.normal);

    final numValue =
        (json['canonical_value'] as num?) ??
        (json['value_numeric'] as num?) ??
        (json['value'] as num?);
    final minVal = (json['refMin'] as num?) ?? (json['ref_min'] as num?);
    final maxVal = (json['refMax'] as num?) ?? (json['ref_max'] as num?);

    return BiomarkerData(
      canonicalKey:
          (json['canonicalKey'] as String?) ??
          (json['canonical_key'] as String?),
      loincCode:
          (json['loincCode'] as String?) ?? (json['loinc_code'] as String?),
      name:
          (json['name'] as String?) ?? (json['display_name'] as String?) ?? '',
      value: numValue?.toDouble() ?? 0.0,
      unit:
          (json['canonical_unit'] as String?) ??
          (json['unit'] as String?) ??
          '',
      refMin: minVal?.toDouble() ?? 0.0,
      refMax: maxVal?.toDouble() ?? 0.0,
      refIntervalText:
          (json['refIntervalText'] as String?) ??
          (json['reference_range'] as String?) ??
          '',
      status: parsedStatus,
    );
  }

  Map<String, dynamic> toJson() => {
    if (canonicalKey != null) 'canonical_key': canonicalKey,
    if (loincCode != null) 'loinc_code': loincCode,
    'name': name,
    'value': value,
    'unit': unit,
    'refMin': refMin,
    'refMax': refMax,
    'refIntervalText': refIntervalText,
    'status': status.name,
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
      date: (json['date'] as String?) ?? (json['test_date'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'label': label,
    'value': value,
    'date': date,
  };
}
