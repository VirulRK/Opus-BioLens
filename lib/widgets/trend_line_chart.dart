import 'package:flutter/material.dart';
import '../theme/biolens_theme.dart';

class TrendLineChartWidget extends StatelessWidget {
  final String title;
  final String refIntervalText;
  final List<double> values;
  final List<String> labels;
  final double refMin;
  final double refMax;
  final String directionText;
  final String netChangeText;

  const TrendLineChartWidget({
    super.key,
    this.title = "Historical Trend (4 Reports)",
    this.refIntervalText = "Ref: 70–99 mg/dL",
    this.values = const [126, 102, 108, 115],
    this.labels = const ["12 Apr", "18 Jun", "20 Aug", "14 Oct"],
    this.refMin = 70,
    this.refMax = 99,
    this.directionText = "Decreasing (Neutral)",
    this.netChangeText = "-8.7%",
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BioLensColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.trending_up, size: 18, color: BioLensColors.primaryDark),
                  const SizedBox(width: 6),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: BioLensColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: BioLensColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: BioLensColors.primary.withValues(alpha: 0.2)),
                ),
                child: Text(
                  refIntervalText,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: BioLensColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Custom Chart Canvas
          SizedBox(
            height: 120,
            width: double.infinity,
            child: CustomPaint(
              painter: _ChartPainter(
                values: values,
                labels: labels,
                refMin: refMin,
                refMax: refMax,
              ),
            ),
          ),

          // Bottom Metric Banner
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: BioLensColors.mintBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: BioLensColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 12, color: BioLensColors.textMuted),
                    children: [
                      const TextSpan(text: "Direction: "),
                      TextSpan(
                        text: directionText,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 12, color: BioLensColors.textMuted),
                    children: [
                      const TextSpan(text: "Net change: "),
                      TextSpan(
                        text: netChangeText,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.primary,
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
    const double minY = 60;
    const double maxY = 140;

    double getY(double val) {
      double clamped = val.clamp(minY, maxY);
      double fraction = (clamped - minY) / (maxY - minY);
      // Top is 15px down for value labels, bottom is 25px up for date labels
      return (size.height - 25) - fraction * (size.height - 45);
    }

    double getX(int index) {
      double step = size.width / (values.length - 1);
      return index * step;
    }

    // 1. Draw Reference Band (Green shaded box between refMin and refMax)
    double refTopY = getY(refMax);
    double refBottomY = getY(refMin);

    final bandPaint = Paint()
      ..color = const Color(0xFFD6F5E7).withValues(alpha: 0.8)
      ..style = PaintingStyle.fill;

    final bandRect = Rect.fromLTRB(0, refTopY, size.width, refBottomY);
    canvas.drawRRect(RRect.fromRectAndRadius(bandRect, const Radius.circular(4)), bandPaint);

    // Dashed line at the top of reference band
    final dashedPaint = Paint()
      ..color = BioLensColors.primary.withValues(alpha: 0.7)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    double dashWidth = 4, dashSpace = 3, startX = 0;
    while (startX < size.width) {
      canvas.drawLine(Offset(startX, refTopY), Offset(startX + dashWidth, refTopY), dashedPaint);
      startX += dashWidth + dashSpace;
    }

    // 2. Draw connecting trend line
    final linePaint = Paint()
      ..color = BioLensColors.primaryDark
      ..strokeWidth = 3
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

    // 3. Draw Dots and Labels
    final dotOuterPaint = Paint()..color = BioLensColors.warning;
    final dotInnerPaint = Paint()..color = Colors.white;

    for (int i = 0; i < values.length; i++) {
      double x = getX(i);
      double y = getY(values[i]);

      // Outer circle
      canvas.drawCircle(Offset(x, y), 5, dotOuterPaint);
      // Inner circle
      canvas.drawCircle(Offset(x, y), 2, dotInnerPaint);

      // Value text above dot
      final valSpan = TextSpan(
        text: values[i].toInt().toString(),
        style: const TextStyle(
          color: BioLensColors.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      );
      final valPainter = TextPainter(
        text: valSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      valPainter.paint(canvas, Offset(x - valPainter.width / 2, y - 18));

      // Date label below on X-axis
      final dateSpan = TextSpan(
        text: labels[i],
        style: const TextStyle(
          color: BioLensColors.textMuted,
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      );
      final datePainter = TextPainter(
        text: dateSpan,
        textDirection: TextDirection.ltr,
      )..layout();
      datePainter.paint(canvas, Offset(x - datePainter.width / 2, size.height - 14));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
