import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';
import '../utility/tap_scale.dart';

/// White rounded card — the base surface of the design. When [selected]
/// it gets the blue outline used for the active room chip in the design.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color color;
  final bool selected;
  final double radius;
  final double? height;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSizes.mdl),
    this.onTap,
    this.onLongPress,
    this.color = AppColors.surface,
    this.selected = false,
    this.radius = AppSizes.radiusCard,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final card = AnimatedContainer(
      duration: AppDurations.medium,
      curve: Curves.easeOut,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: selected ? AppColors.primaryBorder : color,
          width: AppSizes.borderThick,
        ),
      ),
      child: child,
    );
    if (onTap == null && onLongPress == null) return card;
    return TapScale(onTap: onTap, onLongPress: onLongPress, child: card);
  }
}
