import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/count_badge.dart';
import '../../../../core/widgets/common/icon_bubble.dart';

/// One Smart insights card: icon, title, hint, then rows. Long lists show
/// the first [collapsedCount] with a "Show more" toggle. With no rows the
/// card shows [emptyText] instead.
class InsightSection extends StatefulWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? hint;
  final String emptyText;
  final List<Widget> rows;
  final Widget? header; // shown above the rows (e.g. a forecast or a chart)
  final Widget? footer;
  final int collapsedCount;

  const InsightSection({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    this.hint,
    required this.emptyText,
    this.rows = const [],
    this.header,
    this.footer,
    this.collapsedCount = 3,
  });

  @override
  State<InsightSection> createState() => _InsightSectionState();
}

class _InsightSectionState extends State<InsightSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final visible = _expanded ? rows : rows.take(widget.collapsedCount).toList();
    final empty = rows.isEmpty && widget.header == null;
    return AppCard(
      padding: const EdgeInsets.all(AppSizes.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconBubble(icon: widget.icon, size: AppSizes.iconBubbleSm + AppSizes.xs, color: widget.color),
              const SizedBox(width: AppSizes.smd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title, style: AppTextStyles.titleBold),
                    if (widget.hint != null) Text(widget.hint!, style: AppTextStyles.caption),
                  ],
                ),
              ),
              if (rows.isNotEmpty) CountBadge(count: rows.length),
            ],
          ),
          const SizedBox(height: AppSizes.smd),
          if (widget.header != null) ...[widget.header!, if (rows.isNotEmpty) const SizedBox(height: AppSizes.smd)],
          if (empty)
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: AppColors.success, size: AppSizes.iconSm),
                const SizedBox(width: AppSizes.sm),
                Expanded(child: Text(widget.emptyText, style: AppTextStyles.bodySecondary)),
              ],
            ),
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) const Divider(height: AppSizes.md, color: AppColors.divider),
            visible[i],
          ],
          if (rows.length > widget.collapsedCount)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(_expanded ? AppStrings.showLess : '${AppStrings.showMore} (${rows.length - widget.collapsedCount})'),
              ),
            ),
          if (widget.footer != null) ...[const SizedBox(height: AppSizes.sm), widget.footer!],
        ],
      ),
    );
  }
}

/// A row inside an [InsightSection]: title, detail, value on the right and
/// an optional action button under the value.
class InsightRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? value;
  final Color? valueColor;
  final Widget? badge;
  final Widget? action;
  final VoidCallback? onTap;

  const InsightRow({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.valueColor,
    this.badge,
    this.action,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (subtitle != null && subtitle!.isNotEmpty)
                Text(subtitle!, style: AppTextStyles.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
              if (badge != null) ...[const SizedBox(height: AppSizes.xxs), badge!],
            ],
          ),
        ),
        const SizedBox(width: AppSizes.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (value != null) Text(value!, style: AppTextStyles.titleBold.copyWith(color: valueColor)),
            ?action,
          ],
        ),
      ],
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(AppSizes.radiusSm), child: row);
  }
}
