import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/utility/animated_amount.dart';
import '../../../../core/widgets/utility/mini_bar_chart.dart';
import '../../../common_models/report_summary.dart';

/// Card with a title, the period total and a daily bar chart. Today's bar
/// is highlighted when the range includes today.
class SalesChartCard extends StatelessWidget {
  final String title;
  final List<DailyTotal> daily;
  final Widget? trailing;

  const SalesChartCard({super.key, required this.title, required this.daily, this.trailing});

  /// Long custom ranges show only their last 31 days as bars (the total
  /// still covers the whole range).
  static const int _maxBars = 31;

  @override
  Widget build(BuildContext context) {
    final total = daily.fold<double>(0, (s, d) => s + d.sales);
    final shown = daily.length > _maxBars ? daily.sublist(daily.length - _maxBars) : daily;
    final today = DateTime.now();
    final todayIndex = shown.indexWhere((d) => DateFormatter.isSameDay(d.day, today));
    final short = shown.length <= 7;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.caption),
                    AnimatedAmount(value: total, style: AppTextStyles.pageTitle),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          MiniBarChart(
            bars: [
              for (final d in shown)
                ChartBar(short ? DateFormatter.weekday(d.day) : DateFormatter.dayMonth(d.day), d.sales),
            ],
            highlightIndex: todayIndex >= 0 ? todayIndex : null,
            showEveryLabel: short,
          ),
        ],
      ),
    );
  }
}
