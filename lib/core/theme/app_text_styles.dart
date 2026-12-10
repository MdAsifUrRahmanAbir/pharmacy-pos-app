import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';

/// Shared text styles. Font family is inherited from the theme (IBM Plex Sans).
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle headline = TextStyle(
    fontSize: AppSizes.fontXxl + 2,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.2,
    letterSpacing: -0.2,
  );

  static const TextStyle pageTitle = TextStyle(
    fontSize: AppSizes.fontXl + 1,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Small upper-case section label ("TODAY", "QUICK ACTIONS").
  static const TextStyle overline = TextStyle(
    fontSize: AppSizes.fontXs,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
    letterSpacing: 0.8,
  );

  static const TextStyle title = TextStyle(
    fontSize: AppSizes.fontLg,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static const TextStyle titleBold = TextStyle(
    fontSize: AppSizes.fontLg,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontSize: AppSizes.fontMd,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodySecondary = TextStyle(
    fontSize: AppSizes.fontMd,
    color: AppColors.textSecondary,
  );

  static const TextStyle caption = TextStyle(
    fontSize: AppSizes.fontSm,
    color: AppColors.textSecondary,
  );

  static const TextStyle label = TextStyle(
    fontSize: AppSizes.fontSm,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle amount = TextStyle(
    fontSize: AppSizes.fontLg,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle amountLarge = TextStyle(
    fontSize: AppSizes.fontDisplay,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: -0.5,
  );

  static const TextStyle onPrimaryLabel = TextStyle(
    fontSize: AppSizes.fontMd,
    color: AppColors.textOnPrimaryMuted,
  );

  static const TextStyle onPrimaryValue = TextStyle(
    fontSize: AppSizes.fontXl,
    fontWeight: FontWeight.w600,
    color: AppColors.textOnPrimary,
  );
}
