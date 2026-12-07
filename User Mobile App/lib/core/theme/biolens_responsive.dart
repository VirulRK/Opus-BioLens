import 'package:material_ui/material_ui.dart';

/// Responsive layout & safe-area helpers calibrated for:
/// - iPhone 19.5:10 (e.g., 390x760) & 19.5:9 (e.g., 393x852, 430x932)
/// - Android 20:10 (e.g., 360x720, 412x824) & 20:9 (e.g., 360x800, 412x915)
class BioLensResponsive {
  BioLensResponsive._();

  static const double compactWidthBreakpoint = 375;
  static const double maxPhoneContentWidth = 480;

  static bool isCompactWidth(BuildContext context) {
    return MediaQuery.sizeOf(context).width <= compactWidthBreakpoint;
  }

  /// Adaptive horizontal screen padding so 360dp Android screens never crowd or overflow.
  static double horizontalPadding(BuildContext context) {
    return isCompactWidth(context) ? 16 : 20;
  }

  /// Safe bottom inset combining iOS home indicator / Android gesture bar + keyboard height.
  static double bottomSafePadding(BuildContext context, {double extra = 16}) {
    final viewPadding = MediaQuery.viewPaddingOf(context).bottom;
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    return (viewInsets > 0 ? viewInsets : viewPadding) + extra;
  }

  /// Clamps extreme OS font scales so dense biomarker cards stay aligned cleanly.
  static TextScaler clampedTextScaler(BuildContext context) {
    return MediaQuery.textScalerOf(context)
        .clamp(minScaleFactor: 0.9, maxScaleFactor: 1.25);
  }
}
