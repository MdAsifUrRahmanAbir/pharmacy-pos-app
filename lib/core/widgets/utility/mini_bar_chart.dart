import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/currency_formatter.dart';

class ChartBar {
  final String label;
  final double value;
  const ChartBar(this.label, this.value);
}

/// Lightweight animated bar chart (no chart dependency). Bars grow in on
/// first build; tapping a bar shows its value. The [highlightIndex] bar
/// (e.g. today) is drawn in full blue, others in soft blue.
class MiniBarChart extends StatefulWidget {
  final List<ChartBar> bars;
  final int? highlightIndex;
  final double height;
  final bool showEveryLabel;

  const MiniBarChart({
    super.key,
    required this.bars,
    this.highlightIndex,
    this.height = AppSizes.chartHeight,
    this.showEveryLabel = true,
  });

  @override
  State<MiniBarChart> createState() => _MiniBarChartState();
}

class _MiniBarChartState extends State<MiniBarChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final bars = widget.bars;
    if (bars.isEmpty) return SizedBox(height: widget.height);
    final maxValue = bars.map((b) => b.value).fold<double>(0, math.max);
    final labelEvery = widget.showEveryLabel ? 1 : math.max(1, (bars.length / 7).ceil());
    final active = _selected ?? widget.highlightIndex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: AppSizes.lg,
          child: AnimatedSwitcher(
            duration: AppDurations.fast,
            child: active == null || active >= bars.length
                ? const SizedBox.shrink()
                : Align(
                    key: ValueKey(active),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${bars[active].label}  ·  ${CurrencyFormatter.format(bars[active].value)}',
                      style: AppTextStyles.label,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        SizedBox(
          height: widget.height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < bars.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selected = _selected == i ? null : i),
                    child: _Bar(
                      fraction: maxValue <= 0 ? 0 : bars[i].value / maxValue,
                      highlighted: i == active,
                      index: i,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.sm),
        Row(
          children: [
            for (var i = 0; i < bars.length; i++)
              Expanded(
                child: Text(
                  i % labelEvery == 0 ? bars[i].label : '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: AppSizes.fontXs,
                    color: i == active ? AppColors.primary : AppColors.textSecondary,
                    fontWeight: i == active ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  final double fraction;
  final bool highlighted;
  final int index;

  const _Bar({required this.fraction, required this.highlighted, required this.index});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final target = math.max(AppSizes.xs, constraints.maxHeight * fraction);
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: target),
          duration: AppDurations.chart + AppDurations.stagger * index,
          curve: Curves.easeOutBack,
          builder: (context, h, _) => Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedContainer(
              duration: AppDurations.fast,
              height: math.max(0.0, h),
              width: math.min(AppSizes.chartBarMaxWidth, constraints.maxWidth * 0.62),
              decoration: BoxDecoration(
                color: highlighted ? AppColors.primary : AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppSizes.radiusSm),
              ),
            ),
          ),
        );
      },
    );
  }
}
