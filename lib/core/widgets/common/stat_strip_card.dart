import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';
import '../../theme/app_text_styles.dart';

class StatStripItem {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const StatStripItem({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });
}

/// The blue "Temp | Humidity | Energy" card from the design, reused for
/// sales/orders/profit. Values cross-fade when they change.
class StatStripCard extends StatelessWidget {
  final List<StatStripItem> items;

  const StatStripCard({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.mdl),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                const VerticalDivider(
                  color: AppColors.onPrimaryDivider,
                  width: AppSizes.lg,
                  thickness: AppSizes.borderThin,
                  indent: AppSizes.xs,
                  endIndent: AppSizes.xs,
                ),
              Expanded(child: _StatStripCell(item: items[i])),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatStripCell extends StatelessWidget {
  final StatStripItem item;

  const _StatStripCell({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(item.icon, color: item.iconColor, size: AppSizes.iconLg),
        const SizedBox(width: AppSizes.xs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.label, style: AppTextStyles.onPrimaryLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
              AnimatedSwitcher(
                duration: AppDurations.medium,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(anim),
                    child: child,
                  ),
                ),
                child: FittedBox(
                  key: ValueKey(item.value),
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(item.value, style: AppTextStyles.onPrimaryValue, maxLines: 1),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
