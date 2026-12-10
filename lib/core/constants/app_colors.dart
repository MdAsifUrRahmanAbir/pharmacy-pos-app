import 'package:flutter/material.dart';

/// Every color in the app. Pharmacy palette: calm mint-grey canvas, white
/// rounded cards and one clinical teal-green that reads as "health".
class AppColors {
  AppColors._();

  // ---- Brand ----
  static const Color primary = Color(0xFF0E9F8A);
  static const Color primaryDark = Color(0xFF0A7D6C);
  static const Color primarySoft = Color(0xFFE3F5F1);
  static const Color primaryBorder = Color(0xFF5EC4B3);

  // ---- Surfaces ----
  static const Color background = Color(0xFFEEF3F2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF5F8F7);

  // ---- Text ----
  static const Color textPrimary = Color(0xFF111418);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFFA3A9B2);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnPrimaryMuted = Color(0xD9FFFFFF);

  // ---- Lines ----
  static const Color border = Color(0xFFE3E6EA);
  static const Color divider = Color(0xFFF0F2F4);
  static const Color onPrimaryDivider = Color(0x59FFFFFF);

  // ---- Status ----
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFE6F6EC);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFEF3E2);
  static const Color error = Color(0xFFEF4444);
  static const Color errorSoft = Color(0xFFFDECEC);

  // ---- Stat strip icon accents (blue card) ----
  static const Color accentWarm = Color(0xFFFFB020);
  static const Color accentSky = Color(0xFFA7F3E4);
  static const Color accentLime = Color(0xFFB8F27C);

  // ---- Misc ----
  static const Color shimmerBase = Color(0xFFE6E9ED);
  static const Color shimmerHighlight = Color(0xFFF7F8FA);
  static const Color scrim = Color(0x99000000);
  static const Color scannerBackdrop = Color(0xFF000000);
  static const Color scannerFrame = Color(0xFFFFFFFF);
  static const Color shadow = Color(0x14000000);
  static const Color transparent = Color(0x00000000);

  // ---- Pharmacy ----
  /// Prescription-only (Rx) badge.
  static const Color rx = Color(0xFFDC2626);
  static const Color rxSoft = Color(0xFFFDECEC);
  /// Generic-name text under the brand name.
  static const Color generic = Color(0xFF0A7D6C);

  /// Avatar / category tints, picked by hashing a name.
  static const List<Color> tints = [
    Color(0xFF0E9F8A),
    Color(0xFF2563EB),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFF0EA5E9),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
  ];

  static Color tintFor(String seed) {
    if (seed.isEmpty) return tints.first;
    final hash = seed.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
    return tints[hash % tints.length];
  }
}
