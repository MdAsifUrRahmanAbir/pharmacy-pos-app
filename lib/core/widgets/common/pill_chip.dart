import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';
import '../utility/tap_scale.dart';

/// Filter tab: squared chip with a hairline border; the selected one is
/// solid teal. Shows an emoji or icon then a label.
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
        height: compact ? AppSizes.smallCircleButton : AppSizes.chipHeight,
        padding: EdgeInsets.symmetric(horizontal: compact ? AppSizes.md : AppSizes.mdl),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: AppSizes.borderThin,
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
                color: selected ? AppColors.textOnPrimary : AppColors.primary,
              ),
              const SizedBox(width: AppSizes.sm),
            ],
            AnimatedDefaultTextStyle(
              duration: AppDurations.medium,
              style: TextStyle(
                fontSize: compact ? AppSizes.fontSm + 1 : AppSizes.fontMd,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? AppColors.textOnPrimary : AppColors.textPrimary,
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
      height: compact ? AppSizes.smallCircleButton : AppSizes.chipHeight,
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
