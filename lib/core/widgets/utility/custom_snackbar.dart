import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';

/// Consistent floating snackbars.
class CustomSnackBar {
  CustomSnackBar._();

  static void show(BuildContext context, String message, {bool error = false, bool success = false}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final icon = error
        ? Icons.error_outline_rounded
        : success
            ? Icons.check_circle_rounded
            : Icons.info_outline_rounded;
    final iconColor = error ? AppColors.error : (success ? AppColors.success : AppColors.primary);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.textPrimary,
          elevation: 0,
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.fromLTRB(AppSizes.md, 0, AppSizes.md, AppSizes.md),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLg)),
          content: Row(
            children: [
              Icon(icon, color: iconColor, size: AppSizes.iconMd),
              const SizedBox(width: AppSizes.smd),
              Expanded(
                child: Text(message, style: const TextStyle(color: AppColors.textOnPrimary)),
              ),
            ],
          ),
        ),
      );
  }

  static void success(BuildContext context, String message) => show(context, message, success: true);

  static void error(BuildContext context, String message) => show(context, message, error: true);
}
