import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_strings.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/error_mapper.dart';
import '../common/pill_button.dart';

/// Shown when a stream or request fails.
class ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;

  const ErrorState({super.key, required this.error, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppSizes.avatarLg,
              height: AppSizes.avatarLg,
              decoration: const BoxDecoration(color: AppColors.errorSoft, shape: BoxShape.circle),
              child: const Icon(Icons.cloud_off_rounded, color: AppColors.error, size: AppSizes.iconLg),
            ),
            const SizedBox(height: AppSizes.md),
            const Text(AppStrings.somethingWrong, style: AppTextStyles.titleBold),
            const SizedBox(height: AppSizes.xs),
            Text(getErrorMessage(error), style: AppTextStyles.caption, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: AppSizes.md),
              PillButton(label: AppStrings.retry, icon: Icons.refresh_rounded, onTap: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}
