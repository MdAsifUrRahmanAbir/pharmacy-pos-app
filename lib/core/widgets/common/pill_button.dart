import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../utility/tap_scale.dart';

/// White pill button with leading icon ("+ Add device" in the design).
/// [filled] switches to the blue variant.
class PillButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool filled;

  const PillButton({super.key, required this.label, this.icon, this.onTap, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final fg = filled ? AppColors.textOnPrimary : AppColors.textPrimary;
    return TapScale(
      onTap: onTap,
      child: Container(
        height: AppSizes.circleButton + AppSizes.xs,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.mdl),
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusFull),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: fg, size: AppSizes.iconMd),
              const SizedBox(width: AppSizes.xs),
            ],
            Text(label, style: TextStyle(fontSize: AppSizes.fontLg, color: fg, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
