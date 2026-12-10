import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';
import '../utility/tap_scale.dart';

/// Square icon button with a hairline border (search, bell, scan…).
/// [showDot] adds a small red notification dot.
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool showDot;
  final double size;
  final Color background;
  final Color iconColor;
  final String? tooltip;

  const CircleIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.showDot = false,
    this.size = AppSizes.circleButton,
    this.background = AppColors.surface,
    this.iconColor = AppColors.textPrimary,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = TapScale(
      onTap: onTap,
      pressedScale: 0.9,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                border: Border.all(
                  color: background == AppColors.surface ? AppColors.border : background,
                ),
              ),
              child: Icon(icon, color: iconColor, size: size * 0.48),
            ),
            Positioned(
              top: size * 0.14,
              right: size * 0.14,
              child: AnimatedScale(
                scale: showDot ? 1 : 0,
                duration: AppDurations.medium,
                curve: Curves.elasticOut,
                child: Container(
                  width: AppSizes.dot,
                  height: AppSizes.dot,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                    border: Border.all(color: background, width: AppSizes.borderThick),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
