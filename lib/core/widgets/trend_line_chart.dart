import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class TrendLineChartWidget extends StatelessWidget {
  final String? biomarkerName;
  final String? title;
  final String? refIntervalText;
  final List<double>? values;
  final List<String>? labels;
  final double? refMin;
  final double? refMax;
  final String? directionText;
  final String? netChangeText;

  const TrendLineChartWidget({
    super.key,
    this.biomarkerName,
    this.title,
    this.refIntervalText,
    this.values,
    this.labels,
    this.refMin,
    this.refMax,
    this.directionText,
    this.netChangeText,
  });

  @override
  Widget build(BuildContext context) {
    // Resolve dataset based on biomarkerName if custom values aren't provided
    final String activeBiomarker = biomarkerName ?? "Fasting Blood Glucose";

    List<double> chartValues = values ?? const [126.0, 102.0, 108.0, 115.0];
    List<String> chartLabels =
        labels ?? const ["12 Apr", "18 Jun", "20 Aug", "26 Oct"];
    String chartTitle = title ?? "$activeBiomarker Trajectory";
    String chartRefText = refIntervalText ?? "Ref: 70–99 mg/dL";
    double chartRefMin = refMin ?? 70.0;
    double chartRefMax = refMax ?? 99.0;
    String chartDirection = directionText ?? "Upward (+6.5%)";
    String chartNetChange = netChangeText ?? "+6.5%";

    if (values == null) {
      if (activeBiomarker.toLowerCase().contains("cholesterol")) {
        chartValues = const [168.0, 155.0, 148.0, 142.0];
        chartLabels = const ["12 Apr", "18 Jun", "20 Aug", "26 Oct"];
        chartTitle = "LDL Cholesterol Trajectory";
        chartRefText = "Ref: 0–129 mg/dL";
        chartRefMin = 0.0;
        chartRefMax = 129.0;
        chartDirection = "Improving (Down -15.5%)";
        chartNetChange = "-15.5%";
      } else if (activeBiomarker.toLowerCase().contains("hemoglobin")) {
        chartValues = const [13.8, 14.1, 14.5, 14.8];
        chartLabels = const ["12 Apr", "18 Jun", "20 Aug", "26 Oct"];
        chartTitle = "Hemoglobin (Hb) Trajectory";
        chartRefText = "Ref: 13.5–17.5 g/dL";
        chartRefMin = 13.5;
        chartRefMax = 17.5;
        chartDirection = "Optimal & Stable";
        chartNetChange = "+7.2%";
      } else if (activeBiomarker.toLowerCase().contains("vitamin")) {
        chartValues = const [22.0, 26.0, 31.0, 34.0];
        chartLabels = const ["12 Apr", "18 Jun", "20 Aug", "26 Oct"];
        chartTitle = "25-OH Vitamin D Trajectory";
        chartRefText = "Ref: 30–100 ng/mL";
        chartRefMin = 30.0;
        chartRefMax = 100.0;
        chartDirection = "Improving (+54.5%)";
        chartNetChange = "+54.5%";
      }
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
                        chartTitle,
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
                    chartRefText,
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
                values: chartValues,
                labels: chartLabels,
                refMin: chartRefMin,
                refMax: chartRefMax,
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
                        const TextSpan(text: "Trend: "),
                        TextSpan(
                          text: chartDirection,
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
                      const TextSpan(text: "Net: "),
                      TextSpan(
                        text: chartNetChange,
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
    const double hPadding = 24.0;

    double getY(double val) {
      double clamped = val.clamp(minY, maxY);
      double fraction = (clamped - minY) / (maxY - minY);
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

      final dateSpan = TextSpan(
        text: labels[i],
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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
