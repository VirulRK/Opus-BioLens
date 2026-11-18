import 'package:flutter/material.dart';

class BioLensColors {
  // Primary brand greens
  static const Color primary = Color(0xFF007A55);
  static const Color primaryDark = Color(0xFF005A3E);
  static const Color primaryLight = Color(0xFFE6F5EE);
  static const Color mintBackground = Color(0xFFEFF8F4);
  static const Color surface = Colors.white;
  static const Color surfaceSubtle = Color(0xFFF7FAF8);

  // Status & Severity
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color attention = Color(0xFFB45309);
  static const Color attentionLight = Color(0xFFFFFBEB);
  static const Color success = Color(0xFF16A34A);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerLight = Color(0xFFFEE2E2);

  // Caregiver banner & badges
  static const Color caregiverOrange = Color(0xFFD97706);
  static const Color caregiverBannerBg = Color(0xFFEA8C00);

  // Text
  static const Color textPrimary = Color(0xFF0F261C);
  static const Color textSecondary = Color(0xFF4A6357);
  static const Color textMuted = Color(0xFF7B9488);

  // Borders & Dividers
  static const Color border = Color(0xFFDDECE4);
  static const Color borderLight = Color(0xFFEBF4EE);
}

class BioLensTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: BioLensColors.mintBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: BioLensColors.primary,
        primary: BioLensColors.primary,
        surface: BioLensColors.surface,
      ),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: BioLensColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: BioLensColors.textPrimary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: BioLensColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: BioLensColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: BioLensColors.border, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
    );
  }
}
