import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';
import '../../theme/app_text_styles.dart';

class StatStripItem {
  final IconData icon;

  /// Kept for callers; the clinical strip draws every icon in teal so the
  /// numbers, not the colors, carry the meaning.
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

/// White strip of 2–4 key numbers split by hairlines: small upper-case
/// label with an icon on top, the value below. Values cross-fade when
/// they change.
class StatStripCard extends StatelessWidget {
  final List<StatStripItem> items;

  const StatStripCard({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                const VerticalDivider(color: AppColors.border, width: 1, thickness: AppSizes.borderThin),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.smd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(item.icon, color: AppColors.primary, size: AppSizes.iconXs),
              const SizedBox(width: AppSizes.xs),
              Expanded(
                child: Text(
                  item.label.toUpperCase(),
                  style: AppTextStyles.overline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.xs),
          AnimatedSwitcher(
            duration: AppDurations.medium,
            transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
            child: FittedBox(
              key: ValueKey(item.value),
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(item.value, style: AppTextStyles.titleBold.copyWith(fontSize: AppSizes.fontXl), maxLines: 1),
            ),
          ),
        ],
      ),
    );
  }
}
