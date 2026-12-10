import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';

/// Icon on a soft circular background (the light-blue device icons in
/// the design).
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
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: size * 0.48),
    );
  }
}

/// Small outlined circle icon — the faint bluetooth/wifi marks at the
/// top-right of device cards in the design.
class OutlineMarkIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const OutlineMarkIcon({super.key, required this.icon, this.color = AppColors.textHint});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.smallCircleButton,
      height: AppSizes.smallCircleButton,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border, width: AppSizes.borderThick),
      ),
      child: Icon(icon, size: AppSizes.iconSm, color: color),
    );
  }
}
