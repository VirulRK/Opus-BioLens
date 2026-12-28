import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/biomarker_model.dart';
import 'package:biolens/core/models/lab_report_model.dart';
import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/utils/date_utils.dart';

class _ResolvedTrendData {
  final String title;
  final String refText;
  final List<double> values;
  final List<String> labels;
  final double refMin;
  final double refMax;
  final String direction;
  final String netChange;
  final String unit;

  const _ResolvedTrendData({
    required this.title,
    required this.refText,
    required this.values,
    required this.labels,
    required this.refMin,
    required this.refMax,
    required this.direction,
    required this.netChange,
    this.unit = '',
  });
}

class TrendLineChartWidget extends StatelessWidget {
  final String? biomarkerName;
  final String? canonicalKey;
  final String? title;
  final String? refIntervalText;
  final List<double>? values;
  final List<String>? labels;
  final double? refMin;
  final double? refMax;
  final String? directionText;
  final String? netChangeText;

  /// Optional list of reports to compute real cross-report trends dynamically.
  final List<LabReportModel>? reports;

  const TrendLineChartWidget({
    super.key,
    this.biomarkerName,
    this.canonicalKey,
    this.title,
    this.refIntervalText,
    this.values,
    this.labels,
    this.refMin,
    this.refMax,
    this.directionText,
    this.netChangeText,
    this.reports,
  });

  static String _normalizeName(String name) =>
      name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

  static bool _isHbA1c(String normalized) =>
      normalized.contains('hba1c') ||
      normalized.contains('glycated') ||
      RegExp(r'\ba1c\b').hasMatch(normalized);

  static bool _isPlainHemoglobin(String normalized) =>
      !_isHbA1c(normalized) &&
      (normalized.contains('hemoglobin') ||
          normalized.contains('haemoglobin') ||
          RegExp(r'\bhb\b').hasMatch(normalized));

  static bool _isFastingGlucose(String normalized) =>
      !normalized.contains('post') &&
      !normalized.contains('ppbs') &&
      !normalized.contains('random') &&
      (normalized.contains('fasting') && normalized.contains('glucose') ||
          normalized == 'fbs' ||
          normalized == 'fasting blood sugar');

  /// Clinically safe biomarker name matcher preventing distinct assays
  /// (e.g. Hemoglobin g/dL vs HbA1c %, or Fasting Glucose vs PPBS) from colliding.
  static bool matchesBiomarker(String a, String b) {
    final na = _normalizeName(a);
    final nb = _normalizeName(b);
    if (na == nb) return true;

    if (_isHbA1c(na) || _isHbA1c(nb)) {
      return _isHbA1c(na) && _isHbA1c(nb);
    }
    if (_isPlainHemoglobin(na) && _isPlainHemoglobin(nb)) return true;
    if (_isFastingGlucose(na) && _isFastingGlucose(nb)) return true;
    if (na.contains('ldl') && nb.contains('ldl')) return true;
    if (na.contains('hdl') && nb.contains('hdl')) return true;
    if (na.contains('vitamin d') && nb.contains('vitamin d')) return true;
    return false;
  }

  static bool _matchesBiomarker(
    BiomarkerData bio,
    String targetName,
    String? targetCanonicalKey,
  ) {
    // 1. Prefer exact canonicalKey match when available
    if (targetCanonicalKey != null &&
        targetCanonicalKey.isNotEmpty &&
        bio.canonicalKey != null &&
        bio.canonicalKey!.isNotEmpty) {
      return bio.canonicalKey == targetCanonicalKey;
    }
    return matchesBiomarker(bio.name, targetName);
  }

  _ResolvedTrendData? _resolveTrendData() {
    final String activeBiomarker = biomarkerName ?? 'Fasting Blood Glucose';

    // 1. Explicit values passed directly (e.g. from backend /reports/trends/{key})
    if (values != null) {
      final safeLabels =
          labels ?? List<String>.generate(values!.length, (i) => '#${i + 1}');
      final computed = _computeDirectionAndChange(values!);
      return _ResolvedTrendData(
        title: title ?? '$activeBiomarker Trajectory',
        refText: refIntervalText ?? _formatRefBadge(refMin, refMax, ''),
        values: values!,
        labels: safeLabels,
        refMin: refMin ?? 0.0,
        refMax: refMax ?? 100.0,
        direction: directionText ?? computed.$1,
        netChange: netChangeText ?? computed.$2,
      );
    }

    // 2. Real cross-report computation when ReportsStore reports are supplied
    if (reports != null) {
      final matched =
          <
            ({
              DateTime date,
              String label,
              double value,
              double rMin,
              double rMax,
              String rText,
              String unit,
            })
          >[];
      for (final report in reports!) {
        if (report.isProcessing || report.hasAiAnalysisFailed) continue;
        for (final bio in report.biomarkers) {
          if (_matchesBiomarker(bio, activeBiomarker, canonicalKey)) {
            final dt = parseBioLensDate(report.date) ?? DateTime(1970);
            matched.add((
              date: dt,
              label: dt.year > 1970 ? formatShortChartDate(dt) : report.date,
              value: bio.value,
              rMin: bio.refMin,
              rMax: bio.refMax,
              rText: bio.refIntervalText,
              unit: bio.unit,
            ));
            break;
          }
        }
      }
      matched.sort((a, b) => a.date.compareTo(b.date));

      final latest = matched.isNotEmpty ? matched.last : null;
      final vals = matched.map((m) => m.value).toList();
      final lbls = matched.map((m) => m.label).toList();
      final computed = _computeDirectionAndChange(vals);
      final unit = latest?.unit ?? '';
      final resolvedRefText =
          refIntervalText ??
          (latest != null && latest.rText.isNotEmpty
              ? 'Ref: ${latest.rText}${unit.isNotEmpty ? ' $unit' : ''}'
              : _formatRefBadge(
                  refMin ?? latest?.rMin,
                  refMax ?? latest?.rMax,
                  unit,
                ));

      return _ResolvedTrendData(
        title: title ?? '$activeBiomarker Trajectory',
        refText: resolvedRefText,
        values: vals,
        labels: lbls,
        refMin: refMin ?? latest?.rMin ?? 0.0,
        refMax: refMax ?? latest?.rMax ?? 100.0,
        direction: directionText ?? computed.$1,
        netChange: netChangeText ?? computed.$2,
        unit: unit,
      );
    }

    // 3. Legacy mock fallback ONLY for the 4 known HomeTab demo biomarkers;
    //    never silently show fake Fasting Glucose data for unrelated biomarkers!
    final lower = _normalizeName(activeBiomarker);
    if (_isFastingGlucose(lower)) {
      return _ResolvedTrendData(
        title: title ?? 'Fasting Blood Glucose Trajectory',
        refText: refIntervalText ?? 'Ref: 70–99 mg/dL',
        values: const [126.0, 102.0, 108.0, 115.0],
        labels: const ['12 Apr', '18 Jun', '20 Aug', '26 Oct'],
        refMin: refMin ?? 70.0,
        refMax: refMax ?? 99.0,
        direction: directionText ?? 'Decreasing (-8.7%)',
        netChange: netChangeText ?? '-8.7%',
        unit: 'mg/dL',
      );
    }
    if (lower.contains('cholesterol') || lower.contains('ldl')) {
      return _ResolvedTrendData(
        title: title ?? 'LDL Cholesterol Trajectory',
        refText: refIntervalText ?? 'Ref: 0–129 mg/dL',
        values: const [168.0, 155.0, 148.0, 142.0],
        labels: const ['12 Apr', '18 Jun', '20 Aug', '26 Oct'],
        refMin: refMin ?? 0.0,
        refMax: refMax ?? 129.0,
        direction: directionText ?? 'Improving (-15.5%)',
        netChange: netChangeText ?? '-15.5%',
        unit: 'mg/dL',
      );
    }
    if (_isPlainHemoglobin(lower)) {
      return _ResolvedTrendData(
        title: title ?? 'Hemoglobin (Hb) Trajectory',
        refText: refIntervalText ?? 'Ref: 13.5–17.5 g/dL',
        values: const [13.8, 14.1, 14.5, 14.8],
        labels: const ['12 Apr', '18 Jun', '20 Aug', '26 Oct'],
        refMin: refMin ?? 13.5,
        refMax: refMax ?? 17.5,
        direction: directionText ?? 'Optimal & Stable',
        netChange: netChangeText ?? '+7.2%',
        unit: 'g/dL',
      );
    }
    if (lower.contains('vitamin')) {
      return _ResolvedTrendData(
        title: title ?? '25-OH Vitamin D Trajectory',
        refText: refIntervalText ?? 'Ref: 30–100 ng/mL',
        values: const [22.0, 26.0, 31.0, 34.0],
        labels: const ['12 Apr', '18 Jun', '20 Aug', '26 Oct'],
        refMin: refMin ?? 30.0,
        refMax: refMax ?? 100.0,
        direction: directionText ?? 'Improving (+54.5%)',
        netChange: netChangeText ?? '+54.5%',
        unit: 'ng/mL',
      );
    }

    return null;
  }

  static (String, String) _computeDirectionAndChange(List<double> vals) {
    if (vals.length < 2) return ('Insufficient data', '—');
    final first = vals.first;
    final last = vals.last;
    if (first == 0) return ('Stable', '0.0%');
    final pct = ((last - first) / first.abs()) * 100.0;
    final sign = pct > 0 ? '+' : '';
    final formatted = '$sign${pct.toStringAsFixed(1)}%';
    if (pct.abs() < 2.0) return ('Stable', formatted);
    if (pct > 0) return ('Increasing ($formatted)', formatted);
    return ('Decreasing ($formatted)', formatted);
  }

  static String _formatRefBadge(double? minVal, double? maxVal, String unit) {
    if (minVal == null || maxVal == null) return 'Ref: —';
    String fmt(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();
    final suffix = unit.isNotEmpty ? ' $unit' : '';
    return 'Ref: ${fmt(minVal)}–${fmt(maxVal)}$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final activeBiomarker = biomarkerName ?? 'Biomarker';
    final resolved = _resolveTrendData();

    // Insufficient data state (< 2 points) — prevents fake/misleading charts
    if (resolved == null || resolved.values.length < 2) {
      final hasOnePoint = resolved != null && resolved.values.length == 1;
      final singleValText = hasOnePoint
          ? '${resolved.values.first % 1 == 0 ? resolved.values.first.toInt() : resolved.values.first}${resolved.unit.isNotEmpty ? ' ${resolved.unit}' : ''}'
          : null;

      return Container(
        padding: const EdgeInsets.all(18),
        decoration: ShapeDecoration(
          color: Colors.white,
          shape: BioLensShapes.superellipse(
            radius: 20,
            side: const BorderSide(color: BioLensColors.border, width: 1.2),
          ),
          shadows: BioLensShapes.subtleGreenHalo,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.show_chart_rounded,
                  size: 20,
                  color: BioLensColors.forest,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title ?? '$activeBiomarker History',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: BioLensColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: ShapeDecoration(
                color: BioLensColors.mintBackground,
                shape: BioLensShapes.superellipse(
                  radius: 14,
                  side: const BorderSide(color: BioLensColors.border),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.timeline_rounded,
                        size: 18,
                        color: BioLensColors.forest,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          hasOnePoint
                              ? '1 reading recorded ($singleValText on ${resolved.labels.first})'
                              : 'Not enough readings yet',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Upload at least 2 reports containing $activeBiomarker to plot its historical trend.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: BioLensColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: BioLensShapes.superellipse(
          radius: 20,
          side: const BorderSide(color: BioLensColors.border, width: 1.2),
        ),
        shadows: BioLensShapes.subtleGreenHalo,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.show_chart_rounded,
                      size: 20,
                      color: BioLensColors.forest,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        resolved.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: ShapeDecoration(
                    color: BioLensColors.mint,
                    shape: BioLensShapes.superellipse(radius: 12),
                  ),
                  child: Text(
                    resolved.refText,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: BioLensColors.forest,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Custom Chart Canvas with dynamic scaling
          SizedBox(
            height: 130,
            width: double.infinity,
            child: CustomPaint(
              painter: _ChartPainter(
                values: resolved.values,
                labels: resolved.labels,
                refMin: resolved.refMin,
                refMax: resolved.refMax,
              ),
            ),
          ),

          // Bottom Metric Banner
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: ShapeDecoration(
              color: BioLensColors.mintBackground,
              shape: BioLensShapes.superellipse(
                radius: 14,
                side: const BorderSide(color: BioLensColors.border),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: BioLensColors.textSecondary,
                      ),
                      children: [
                        const TextSpan(text: 'Trend: '),
                        TextSpan(
                          text: resolved.direction,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: BioLensColors.textSecondary,
                    ),
                    children: [
                      const TextSpan(text: 'Net: '),
                      TextSpan(
                        text: resolved.netChange,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.forest,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final double refMin;
  final double refMax;

  _ChartPainter({
    required this.values,
    required this.labels,
    required this.refMin,
    required this.refMax,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    // Dynamic scaling based on actual data bounds
    double dataMin = values.reduce((a, b) => a < b ? a : b);
    double dataMax = values.reduce((a, b) => a > b ? a : b);
    double boundMin = dataMin < refMin ? dataMin : refMin;
    double boundMax = dataMax > refMax ? dataMax : refMax;

    double span = boundMax - boundMin;
    if (span <= 0) span = 1.0;

    final double minY = (boundMin - span * 0.25).clamp(0.0, double.infinity);
    final double maxY = boundMax + span * 0.25;
    final double yRange = (maxY - minY) <= 0 ? 1.0 : (maxY - minY);
    const double hPadding = 24.0;

    double getY(double val) {
      double clamped = val.clamp(minY, maxY);
      double fraction = (clamped - minY) / yRange;
      return (size.height - 28) - fraction * (size.height - 50);
    }

    double getX(int index) {
      if (values.length <= 1) return size.width / 2;
      double step = (size.width - (hPadding * 2)) / (values.length - 1);
      return hPadding + (index * step);
    }

    double refTopY = getY(refMax);
    double refBottomY = getY(refMin);

    final bandPaint = Paint()
      ..color = BioLensColors.mint.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;

    // Draw reference band
    final bandRect = Rect.fromLTRB(0, refTopY, size.width, refBottomY);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bandRect, const Radius.circular(6)),
      bandPaint,
    );

    final dashedPaint = Paint()
      ..color = BioLensColors.forest.withValues(alpha: 0.4)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    double dashWidth = 5, dashSpace = 4, startX = 0;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, refTopY),
        Offset(startX + dashWidth, refTopY),
        dashedPaint,
      );
      startX += dashWidth + dashSpace;
    }

    final linePaint = Paint()
      ..color = BioLensColors.forest
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    for (int i = 0; i < values.length; i++) {
      double x = getX(i);
      double y = getY(values[i]);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, linePaint);

    final dotOuterPaint = Paint()..color = BioLensColors.forest;
    final dotInnerPaint = Paint()..color = Colors.white;

    for (int i = 0; i < values.length; i++) {
      double x = getX(i);
      double y = getY(values[i]);

      canvas.drawCircle(Offset(x, y), 5.5, dotOuterPaint);
      canvas.drawCircle(Offset(x, y), 2.2, dotInnerPaint);

      final String valString = (values[i] % 1 == 0)
          ? values[i].toInt().toString()
          : values[i].toStringAsFixed(1);
      final valSpan = TextSpan(
        text: valString,
        style: const TextStyle(
          color: BioLensColors.textPrimary,
          fontSize: 12.5,
          fontWeight: FontWeight.w900,
        ),
      );
      final valPainter = TextPainter(
        text: valSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      valPainter.paint(canvas, Offset(x - valPainter.width / 2, y - 18));

      final labelText = i < labels.length ? labels[i] : '';
      final dateSpan = TextSpan(
        text: labelText,
        style: const TextStyle(
          color: BioLensColors.textMuted,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      );
      final datePainter = TextPainter(
        text: dateSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      datePainter.paint(
        canvas,
        Offset(x - datePainter.width / 2, size.height - 12),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.labels != labels ||
      oldDelegate.refMin != refMin ||
      oldDelegate.refMax != refMax;
}
