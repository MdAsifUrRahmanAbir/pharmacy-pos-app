import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';
import '../../utils/currency_formatter.dart';
import '../utility/tap_scale.dart';

/// "–  2  +" pill used for cart lines. Tapping the number calls [onTapValue]
/// (to type an exact/fractional quantity).
class QtyStepper extends StatelessWidget {
  final double value;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback? onTapValue;
  final String unit;

  const QtyStepper({
    super.key,
    required this.value,
    required this.onIncrement,
    required this.onDecrement,
    this.onTapValue,
    this.unit = '',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSizes.smallCircleButton + AppSizes.xs,
      padding: const EdgeInsets.all(AppSizes.xxs),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(icon: value <= 1 ? Icons.delete_outline_rounded : Icons.remove_rounded, onTap: onDecrement),
          GestureDetector(
            onTap: onTapValue,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: AppSizes.xl),
              child: AnimatedSwitcher(
                duration: AppDurations.fast,
                transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                child: Text(
                  unit.isEmpty || unit == 'pcs'
                      ? CurrencyFormatter.qty(value)
                      : '${CurrencyFormatter.qty(value)} $unit',
                  key: ValueKey(value),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: AppSizes.fontMd, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
          _StepButton(icon: Icons.add_rounded, onTap: onIncrement, filled: true),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  const _StepButton({required this.icon, required this.onTap, this.filled = false});

  @override
  Widget build(BuildContext context) {
    return TapScale(
      onTap: onTap,
      pressedScale: 0.85,
      child: Container(
        width: AppSizes.smallCircleButton,
        height: AppSizes.smallCircleButton,
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : AppColors.surface,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: AppSizes.iconSm,
          color: filled ? AppColors.textOnPrimary : AppColors.textPrimary,
        ),
      ),
    );
  }
}
