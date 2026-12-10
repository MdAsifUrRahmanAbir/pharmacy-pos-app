import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';

/// Pill shown over the camera after each scan.
class ScanResultToast extends StatelessWidget {
  final String message;
  final bool success;

  const ScanResultToast({super.key, required this.message, required this.success});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSizes.buttonHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.mdl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            success ? Icons.check_circle_rounded : Icons.help_outline_rounded,
            color: success ? AppColors.success : AppColors.warning,
          ),
          const SizedBox(width: AppSizes.sm),
          Flexible(
            child: Text(
              message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: AppSizes.fontMd, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
