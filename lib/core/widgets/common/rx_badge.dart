import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_strings.dart';

/// Small red "Rx" mark for prescription-only medicines.
class RxBadge extends StatelessWidget {
  const RxBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: AppStrings.rxOnly,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.xs + 2, vertical: AppSizes.xxs),
        decoration: BoxDecoration(
          color: AppColors.rxSoft,
          border: Border.all(color: AppColors.rx.withValues(alpha: 0.35)),
          borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        ),
        child: const Text(
          AppStrings.rxShort,
          style: TextStyle(
            color: AppColors.rx,
            fontSize: AppSizes.fontXs,
            fontWeight: FontWeight.w800,
            fontStyle: FontStyle.italic,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}
