import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';

/// Blue rounded-square count ("Connected devices [6]" in the design).
/// The number pops when it changes.
class CountBadge extends StatelessWidget {
  final int count;

  const CountBadge({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: AppSizes.smallCircleButton),
      height: AppSizes.smallCircleButton + AppSizes.xs,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        border: Border.all(color: AppColors.primaryBorder, width: AppSizes.borderThick),
      ),
      child: AnimatedSwitcher(
        duration: AppDurations.medium,
        transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
        child: Text(
          '$count',
          key: ValueKey(count),
          style: const TextStyle(
            color: AppColors.textOnPrimary,
            fontSize: AppSizes.fontLg,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
