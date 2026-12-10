import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';
import '../utility/tap_scale.dart';

/// The rounded chip from the design ("Living room", "Bedroom"…). Shows an
/// emoji or icon then a label; when [selected] it gets the blue outline.
class PillChip extends StatelessWidget {
  final String label;
  final String? emoji;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;
  final bool compact;

  const PillChip({
    super.key,
    required this.label,
    this.emoji,
    this.icon,
    this.selected = false,
    this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return TapScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.medium,
        curve: Curves.easeOut,
        height: compact ? AppSizes.circleButton - AppSizes.sm : AppSizes.chipHeight,
        padding: EdgeInsets.symmetric(horizontal: compact ? AppSizes.md : AppSizes.mdl),
        decoration: BoxDecoration(
          color: selected && compact ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(compact ? AppSizes.radiusFull : AppSizes.radiusChip),
          border: Border.all(
            color: selected ? AppColors.primaryBorder : AppColors.surface,
            width: AppSizes.borderThick,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emoji != null) ...[
              Text(emoji!, style: TextStyle(fontSize: compact ? AppSizes.fontLg : AppSizes.fontXl)),
              const SizedBox(width: AppSizes.sm),
            ] else if (icon != null) ...[
              Icon(
                icon,
                size: AppSizes.iconSm,
                color: selected && compact ? AppColors.textOnPrimary : AppColors.primary,
              ),
              const SizedBox(width: AppSizes.sm),
            ],
            AnimatedDefaultTextStyle(
              duration: AppDurations.medium,
              style: TextStyle(
                fontSize: compact ? AppSizes.fontMd : AppSizes.fontLg,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected && compact ? AppColors.textOnPrimary : AppColors.textPrimary,
                fontFamily: DefaultTextStyle.of(context).style.fontFamily,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal scrolling row of [PillChip]s for single-choice filters.
class PillChipBar extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;
  final bool compact;
  final EdgeInsetsGeometry padding;
  final String? Function(String option)? emojiFor;
  final IconData? Function(String option)? iconFor;
  final String Function(String option)? labelFor;

  const PillChipBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.compact = true,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSizes.mdl),
    this.emojiFor,
    this.iconFor,
    this.labelFor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: compact ? AppSizes.circleButton - AppSizes.sm : AppSizes.chipHeight,
      child: ListView.separated(
        padding: padding,
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSizes.sm),
        itemBuilder: (context, i) {
          final o = options[i];
          return PillChip(
            label: labelFor?.call(o) ?? o,
            emoji: emojiFor?.call(o),
            icon: iconFor?.call(o),
            compact: compact,
            selected: o == selected,
            onTap: () => onSelected(o),
          );
        },
      ),
    );
  }
}
