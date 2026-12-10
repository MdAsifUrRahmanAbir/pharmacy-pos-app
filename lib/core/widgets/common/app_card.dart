import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';
import '../utility/tap_scale.dart';

/// Flat white card with a hairline border — the base surface of the
/// clinical design. When [selected] the border turns teal.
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
          color: selected ? AppColors.primaryBorder : AppColors.border,
          width: selected ? AppSizes.borderThick : AppSizes.borderThin,
        ),
      ),
      child: child,
    );
    if (onTap == null && onLongPress == null) return card;
    return TapScale(onTap: onTap, onLongPress: onLongPress, child: card);
  }
}
