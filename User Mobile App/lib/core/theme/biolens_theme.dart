import 'package:material_ui/material_ui.dart';

/// Single source of truth for all BioLens brand, surface, semantic, and accent colors.
class BioLensColors {
  BioLensColors._();

  // Primary brand greens
  static const Color forest = Color(0xFF1B5E20);
  static const Color primary = Color(0xFF1B5E20);
  static const Color primaryDark = Color(0xFF144517);
  static const Color emerald = Color(0xFF2E7D32);
  static const Color emeraldDeep = Color(0xFF0E7A50);
  static const Color emeraldAccent = Color(0xFF10B981);
  static const Color emeraldVibrant = Color(0xFF00A854);
  static const Color leaf = Color(0xFF388E3C);
  static const Color primaryLight = Color(0xFFE8F5E9);
  static const Color mint = Color(0xFFE8F5E9);
  static const Color mintSoft = Color(0xFFD1FAE5);
  static const Color mintBorder = Color(0xFFA7F3D0);
  static const Color mintGlow = Color(0xFF6EE7B7);
  static const Color mintBright = Color(0xFF34D399);
  static const Color mintHighlight = Color(0xFF4ADE80);
  static const Color mintLightAccent = Color(0xFF86EFAC);
  static const Color mintSuccess = Color(0xFF00D26A);
  static const Color mintTint = Color(0xFFC7EDE0);

  // Surfaces & backgrounds (unified across all screens)
  static const Color mintBackground = Color(0xFFF9FAFB);
  static const Color scaffoldBackground = Color(0xFFF9FAFB);
  static const Color surface = Colors.white;
  static const Color surfaceSubtle = Color(0xFFF4F6F4);
  static const Color surfaceSoft = Color(0xFFF9FAF8);
  static const Color surfaceTinted = Color(0xFFF3FAF5);
  static const Color surfaceSelected = Color(0xFFF0FDF4);
  static const Color heroGreen = Color(0xFF1E3A1E);

  // Status & severity
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color attention = Color(0xFFB45309);
  static const Color attentionLight = Color(0xFFFFFBEB);
  static const Color success = Color(0xFF16A34A);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerLight = Color(0xFFFEE2E2);
  static const Color dangerSurface = Color(0xFFFEF7F6);
  static const Color info = Color(0xFF0284C7);
  static const Color infoDark = Color(0xFF0369A1);
  static const Color infoLight = Color(0xFFE0F2FE);
  static const Color infoSurface = Color(0xFFF0F9FF);

  // Secondary category accents
  static const Color tealAccent = Color(0xFF0D9488);
  static const Color purpleAccent = Color(0xFF7C3AED);
  static const Color orangeAccent = Color(0xFFEA580C);
  static const Color indigoDark = Color(0xFF1E3A8A);

  // Caregiver banner & badges
  static const Color caregiverOrange = Color(0xFFD97706);
  static const Color caregiverBannerBg = Color(0xFFEA8C00);

  // Text colors
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF6B7280);

  // Borders, dividers & shadows
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderLight = Color(0xFFF3F4F6);
  static const Color subtleShadow = Color(0x08000000);
}

/// Standardized 6-step corner radius scale across all cards, chips, inputs, and modals.
class BioLensRadii {
  BioLensRadii._();

  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double sheet = 28;
  static const double pill = 32;
}

/// Standardized 4pt spacing scale.
class BioLensSpacing {
  BioLensSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double section = 28;
}

/// Single source of truth for BioLens typography.
/// Uses the bundled default 'Roboto' family until custom .ttf assets are declared in pubspec.yaml.
class BioLensTypography {
  BioLensTypography._();

  static const String primaryFontFamily = 'Roboto';
  static const String monoFontFamily = 'monospace';

  static TextTheme get textTheme => const TextTheme(
    displayLarge: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 28,
      fontWeight: FontWeight.w800,
      color: BioLensColors.textPrimary,
      letterSpacing: -0.6,
    ),
    headlineMedium: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 22,
      fontWeight: FontWeight.w800,
      color: BioLensColors.textPrimary,
      letterSpacing: -0.4,
    ),
    titleLarge: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: BioLensColors.textPrimary,
    ),
    titleMedium: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: BioLensColors.textPrimary,
    ),
    bodyLarge: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w400,
      color: BioLensColors.textPrimary,
    ),
    bodyMedium: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: BioLensColors.textSecondary,
    ),
    labelLarge: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: BioLensColors.textPrimary,
    ),
    labelSmall: TextStyle(
      fontFamily: primaryFontFamily,
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: BioLensColors.textMuted,
    ),
  );

  static TextStyle style({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
    bool isMono = false,
  }) {
    return TextStyle(
      fontFamily: isMono ? monoFontFamily : primaryFontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? BioLensColors.textPrimary,
      height: height,
      letterSpacing: letterSpacing,
    );
  }
}

class BioLensShapes {
  BioLensShapes._();

  /// Subtle greenish irregular halo shadow for cards and widgets
  static List<BoxShadow> get subtleGreenHalo => [
    BoxShadow(
      color: BioLensColors.emeraldAccent.withValues(alpha: 0.08),
      blurRadius: 16,
      spreadRadius: 1,
      offset: const Offset(0, 3),
    ),
    BoxShadow(
      color: BioLensColors.mintBright.withValues(alpha: 0.04),
      blurRadius: 28,
      spreadRadius: 2,
      offset: const Offset(2, -2),
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.02),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];

  /// Superellipse (squircle) continuous curve border with clean seam-free borders
  static ShapeBorder superellipse({
    double radius = BioLensRadii.xl,
    Color? borderColor,
    double borderWidth = 1.0,
    BorderSide? side,
  }) {
    final effectiveSide =
        side ??
        (borderColor != null
            ? BorderSide(color: borderColor, width: borderWidth)
            : BorderSide.none);

    if (effectiveSide != BorderSide.none && effectiveSide.width > 0) {
      return RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: effectiveSide,
      );
    }

    return ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(radius * 1.8),
      side: BorderSide.none,
    );
  }

  /// Superellipse ShapeDecoration for Containers
  static ShapeDecoration decoration({
    required Color color,
    double radius = BioLensRadii.xl,
    Color? borderColor,
    double borderWidth = 1.0,
    BorderSide? side,
    List<BoxShadow>? shadows,
  }) {
    return ShapeDecoration(
      color: color,
      shape: superellipse(
        radius: radius,
        borderColor: borderColor,
        borderWidth: borderWidth,
        side: side,
      ),
      shadows: shadows ?? (color == Colors.white ? subtleGreenHalo : null),
    );
  }
}

class BioLensTheme {
  BioLensTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: BioLensColors.mintBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: BioLensColors.forest,
        primary: BioLensColors.forest,
        surface: BioLensColors.surface,
      ),
      fontFamily: BioLensTypography.primaryFontFamily,
      textTheme: BioLensTypography.textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: BioLensTypography.primaryFontFamily,
          color: BioLensColors.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.6,
        ),
        iconTheme: IconThemeData(color: BioLensColors.textPrimary),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: BioLensShapes.superellipse(radius: BioLensRadii.sheet),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.white,
        shape: BioLensShapes.superellipse(radius: BioLensRadii.pill),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: BioLensColors.forest,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          shape: BioLensShapes.superellipse(
            radius: BioLensRadii.xl,
          ) as OutlinedBorder,
          textStyle: const TextStyle(
            fontFamily: BioLensTypography.primaryFontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BioLensColors.forest,
          side: const BorderSide(color: BioLensColors.border, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: BioLensShapes.superellipse(
            radius: BioLensRadii.lg,
          ) as OutlinedBorder,
          textStyle: const TextStyle(
            fontFamily: BioLensTypography.primaryFontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: BioLensColors.surface,
        elevation: 0,
        shape: BioLensShapes.superellipse(
          radius: BioLensRadii.xl,
          borderColor: BioLensColors.border,
          borderWidth: 1,
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BioLensRadii.xl),
          borderSide: const BorderSide(color: BioLensColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BioLensRadii.xl),
          borderSide: const BorderSide(color: BioLensColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BioLensRadii.xl),
          borderSide: const BorderSide(color: BioLensColors.forest, width: 1.8),
        ),
        hintStyle: const TextStyle(
          color: BioLensColors.textMuted,
          fontSize: 14,
        ),
      ),
    );
  }
}
