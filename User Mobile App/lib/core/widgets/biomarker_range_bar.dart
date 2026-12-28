import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:material_ui/material_ui.dart';

class BiomarkerRangeBar extends StatelessWidget {
  final double currentValue;
  final double refMin;
  final double refMax;
  final double trackHeight;
  final double dotDiameter;
  final bool isHigh;
  final bool isLow;

  const BiomarkerRangeBar({
    super.key,
    required this.currentValue,
    required this.refMin,
    required this.refMax,
    this.trackHeight = 8.0,
    this.dotDiameter = 14.0,
    this.isHigh = false,
    this.isLow = false,
  });

  @override
  Widget build(BuildContext context) {
    // Determine dynamic display bounds
    double effectiveRefMin = refMin;
    double effectiveRefMax = refMax;
    if (effectiveRefMax <= effectiveRefMin) {
      effectiveRefMax = effectiveRefMin + 1.0;
    }

    final double refSpan = effectiveRefMax - effectiveRefMin;
    final double lowerBuffer = (effectiveRefMin > 0) ? (refSpan * 0.6) : 0.0;
    final double displayMin = (effectiveRefMin - lowerBuffer).clamp(
      0.0,
      double.infinity,
    );

    final double higherBuffer = refSpan * 0.8;
    final double candidateMax = effectiveRefMax + higherBuffer;
    final double displayMax = currentValue > candidateMax
        ? (currentValue * 1.15)
        : candidateMax;

    final double totalRange = displayMax - displayMin > 0
        ? (displayMax - displayMin)
        : 1.0;

    // Fractions across the track (0.0 to 1.0)
    final double healthyStartFraction =
        ((effectiveRefMin - displayMin) / totalRange).clamp(0.0, 1.0);
    final double healthyEndFraction =
        ((effectiveRefMax - displayMin) / totalRange).clamp(0.0, 1.0);
    final double currentFraction = ((currentValue - displayMin) / totalRange)
        .clamp(0.0, 1.0);

    final bool isAbnormal =
        isHigh ||
        isLow ||
        currentValue < effectiveRefMin ||
        currentValue > effectiveRefMax;

    // More punchy, vivid red for non-healthy range, and intensely saturated bright green for suitable area
    const Color nonHealthyRed = BioLensColors.danger; // Punchy vivid red
    const Color suitableGreen = BioLensColors
        .mintSuccess; // Intensely saturated bright green (not dark)
    final Color dotColor = isAbnormal
        ? BioLensColors.danger
        : BioLensColors.emeraldVibrant;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth.isFinite
            ? constraints.maxWidth.clamp(0.0, double.infinity)
            : 0.0;
        final double maxDotX = (width - dotDiameter).clamp(
          0.0,
          double.infinity,
        );
        final double dotPositionX = (currentFraction * maxDotX).clamp(
          0.0,
          maxDotX,
        );

        return SizedBox(
          width: width,
          height: dotDiameter + 2,
          child: Stack(
            alignment: Alignment.centerLeft,
            clipBehavior: Clip.none,
            children: [
              // 1. Segmented Bar with Less Saturated Red Non-Healthy Zones & Brighter Green Healthy Zone
              ClipRRect(
                borderRadius: BorderRadius.circular(trackHeight / 2),
                child: SizedBox(
                  width: width,
                  height: trackHeight,
                  child: Row(
                    children: [
                      // Non-healthy low range (Less saturated red) - only if refMin > 0
                      if (healthyStartFraction > 0.01)
                        Expanded(
                          flex: (healthyStartFraction * 1000).toInt(),
                          child: Container(color: nonHealthyRed),
                        ),

                      // Healthy normal reference range (Brighter green)
                      Expanded(
                        flex:
                            (((healthyEndFraction - healthyStartFraction).clamp(
                                      0.05,
                                      1.0,
                                    )) *
                                    1000)
                                .toInt(),
                        child: Container(color: suitableGreen),
                      ),

                      // Non-healthy high range (Less saturated red)
                      if ((1.0 - healthyEndFraction) > 0.01)
                        Expanded(
                          flex:
                              (((1.0 - healthyEndFraction).clamp(0.01, 1.0)) *
                                      1000)
                                  .toInt(),
                          child: Container(color: nonHealthyRed),
                        ),
                    ],
                  ),
                ),
              ),

              // 2. Current Amount Indicator Dot
              Positioned(
                left: dotPositionX,
                child: Container(
                  width: dotDiameter,
                  height: dotDiameter,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        blurRadius: 4,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
