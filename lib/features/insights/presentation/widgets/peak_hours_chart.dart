import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';

/// 24 small bars — sales per hour of the day. [highlight] hours are drawn
/// in the primary color, the rest muted. Hours with no sales at the start
/// and end of the day are trimmed.
class PeakHoursChart extends StatelessWidget {
  final List<double> byHour;
  final Set<int> highlight;

  const PeakHoursChart({super.key, required this.byHour, this.highlight = const {}});

  static const double _height = 72;

  @override
  Widget build(BuildContext context) {
    var first = byHour.indexWhere((v) => v > 0);
    var last = byHour.lastIndexWhere((v) => v > 0);
    if (first < 0) return const SizedBox.shrink();
    first = math.max(0, first - 1);
    last = math.min(23, last + 1);
    final maxV = byHour.reduce(math.max);

    String label(int h) => '${h % 12 == 0 ? 12 : h % 12}${h < 12 ? 'a' : 'p'}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: _height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var h = first; h <= last; h++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: Container(
                      height: maxV <= 0 ? 0 : math.max(2, byHour[h] / maxV * _height),
                      decoration: BoxDecoration(
                        color: highlight.contains(h) ? AppColors.primary : AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(AppSizes.xxs),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.xxs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label(first), style: AppTextStyles.caption),
            Text(label(((first + last) / 2).round()), style: AppTextStyles.caption),
            Text(label(last), style: AppTextStyles.caption),
          ],
        ),
      ],
    );
  }
}
