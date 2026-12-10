import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../utility/tap_scale.dart';

/// Compact action button with leading icon ("+ Add"). Teal outline by
/// default; [filled] switches to the solid teal variant.
class PillButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool filled;

  const PillButton({super.key, required this.label, this.icon, this.onTap, this.filled = false});

  @override
  Widget build(BuildContext context) {
    final fg = filled ? AppColors.textOnPrimary : AppColors.primary;
    return TapScale(
      onTap: onTap,
      child: Container(
        height: AppSizes.smallCircleButton + AppSizes.xs,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.smd),
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(color: AppColors.primary, width: AppSizes.borderThin),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: fg, size: AppSizes.iconSm),
              const SizedBox(width: AppSizes.xs),
            ],
            Text(label, style: TextStyle(fontSize: AppSizes.fontMd, color: fg, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
