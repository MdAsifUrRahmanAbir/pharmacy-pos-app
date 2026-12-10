import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';

/// Icon on a soft tinted rounded-square tile.
class IconBubble extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;
  final Color? background;

  const IconBubble({
    super.key,
    required this.icon,
    this.size = AppSizes.iconBubble,
    this.color = AppColors.primary,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(size * 0.24),
      ),
      child: Icon(icon, color: color, size: size * 0.48),
    );
  }
}

/// Small outlined square mark icon (e.g. "has barcode").
class OutlineMarkIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const OutlineMarkIcon({super.key, required this.icon, this.color = AppColors.textHint});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.smallCircleButton - AppSizes.xs,
      height: AppSizes.smallCircleButton - AppSizes.xs,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        border: Border.all(color: AppColors.border),
      ),
      child: Icon(icon, size: AppSizes.iconSm, color: color),
    );
  }
}
