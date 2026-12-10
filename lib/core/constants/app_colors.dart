import 'package:flutter/material.dart';

/// Every color in the app. "Clinical clean" palette: near-white canvas,
/// flat white cards with hairline borders and one deep clinical teal.
class AppColors {
  AppColors._();

  // ---- Brand ----
  static const Color primary = Color(0xFF0B6E79);
  static const Color primaryDark = Color(0xFF07525A);
  static const Color primarySoft = Color(0xFFE6F1F2);
  static const Color primaryBorder = Color(0xFF0B6E79);

  // ---- Surfaces ----
  static const Color background = Color(0xFFF4F6F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF0F3F5);

  // ---- Text ----
  static const Color textPrimary = Color(0xFF0F1B24);
  static const Color textSecondary = Color(0xFF5B6B78);
  static const Color textHint = Color(0xFF98A4AE);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnPrimaryMuted = Color(0xD9FFFFFF);

  // ---- Lines ----
  static const Color border = Color(0xFFDCE3E8);
  static const Color divider = Color(0xFFE9EEF1);
  static const Color onPrimaryDivider = Color(0x59FFFFFF);
  /// Translucent white fill for buttons sitting on the teal header.
  static const Color onPrimaryOverlay = Color(0x24FFFFFF);

  // ---- Status ----
  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFE6F6EC);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF3E2);
  static const Color error = Color(0xFFDC2626);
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
  static const Color generic = Color(0xFF07525A);

  /// Avatar / category tints, picked by hashing a name.
  static const List<Color> tints = [
    Color(0xFF0B6E79),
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
