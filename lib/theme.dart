import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GoldColors {
  static const Color bgDark = Color(0xFF070709);
  static const Color bgCard = Color(0xFF111116);
  static const Color bgSurface = Color(0xFF17171F);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldBright = Color(0xFFF3D27A);
  static const Color onGold = Color(0xFF0B0A08);
  static const Color textPrimary = Color(0xFFF7F4EC);
  static const Color textMuted = Color(0xFFA9A292);
  static const Color success = Color(0xFF2ECC71);
  static const Color warning = Color(0xFFF5B041);
  static const Color danger = Color(0xFFE74C3C);
}

ThemeData buildLuxuryTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: GoldColors.bgDark,
    colorScheme: const ColorScheme.dark(
      primary: GoldColors.gold,
      onPrimary: GoldColors.onGold,
      secondary: GoldColors.goldBright,
      surface: GoldColors.bgCard,
      onSurface: GoldColors.textPrimary,
      error: GoldColors.danger,
    ),
    textTheme: GoogleFonts.cairoTextTheme(base.textTheme).apply(
      bodyColor: GoldColors.textPrimary,
      displayColor: GoldColors.textPrimary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: GoldColors.bgDark,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.cairo(
        color: GoldColors.goldBright,
        fontSize: 19,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: GoldColors.bgCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: GoldColors.gold.withValues(alpha: 0.22)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: GoldColors.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: GoldColors.gold.withValues(alpha: 0.32)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: GoldColors.bgSurface,
      hintStyle: const TextStyle(color: GoldColors.textMuted),
      labelStyle: const TextStyle(color: GoldColors.goldBright),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: GoldColors.gold.withValues(alpha: 0.25)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: GoldColors.gold.withValues(alpha: 0.2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: GoldColors.gold, width: 1.6),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: GoldColors.gold,
        foregroundColor: GoldColors.onGold,
        textStyle: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: GoldColors.goldBright,
        side: BorderSide(color: GoldColors.gold.withValues(alpha: 0.48)),
        textStyle: GoogleFonts.cairo(fontWeight: FontWeight.w600, fontSize: 13),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: GoldColors.bgSurface,
      contentTextStyle: GoogleFonts.cairo(color: GoldColors.textPrimary),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: GoldColors.gold.withValues(alpha: 0.35)),
      ),
    ),
  );
}
