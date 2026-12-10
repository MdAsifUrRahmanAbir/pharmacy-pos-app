import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';

class BreakdownRow {
  final String label;
  final double value;
  final String? caption;
  final IconData? icon;

  const BreakdownRow({required this.label, required this.value, this.caption, this.icon});
}

/// Titled list of rows with animated proportional bars — used for
/// payment methods, top products and expense categories.
class BreakdownCard extends StatelessWidget {
  final String title;
  final IconData titleIcon;
  final List<BreakdownRow> rows;
  final String emptyText;

  const BreakdownCard({
    super.key,
    required this.title,
    required this.titleIcon,
    required this.rows,
    required this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    final max = rows.fold<double>(0, (m, r) => r.value > m ? r.value : m);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(titleIcon, color: AppColors.primary, size: AppSizes.iconSm),
              const SizedBox(width: AppSizes.sm),
              Text(title, style: AppTextStyles.titleBold),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          if (rows.isEmpty) Text(emptyText, style: AppTextStyles.caption),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSizes.smd),
            _BarRow(row: rows[i], fraction: max <= 0 ? 0 : rows[i].value / max, index: i),
          ],
        ],
      ),
    );
  }
}

class _BarRow extends StatelessWidget {
  final BreakdownRow row;
  final double fraction;
  final int index;

  const _BarRow({required this.row, required this.fraction, required this.index});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (row.icon != null) ...[
              Icon(row.icon, size: AppSizes.iconSm, color: AppColors.textSecondary),
              const SizedBox(width: AppSizes.xs),
            ],
            Expanded(
              child: Text(row.label, style: AppTextStyles.body, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (row.caption != null) ...[
              Text(row.caption!, style: AppTextStyles.caption),
              const SizedBox(width: AppSizes.sm),
            ],
            Text(CurrencyFormatter.format(row.value), style: AppTextStyles.label),
          ],
        ),
        const SizedBox(height: AppSizes.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSizes.radiusFull),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: fraction),
            duration: AppDurations.chart + AppDurations.stagger * index,
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: AppSizes.sm,
              backgroundColor: AppColors.primarySoft,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}
