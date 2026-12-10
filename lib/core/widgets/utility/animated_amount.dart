import 'package:flutter/material.dart';

import '../../constants/app_durations.dart';
import '../../utils/currency_formatter.dart';

/// Money value that counts smoothly to its new value (cart total,
/// dashboard figures).
class AnimatedAmount extends StatelessWidget {
  final double value;
  final TextStyle? style;
  final bool compact;
  final Duration duration;

  const AnimatedAmount({
    super.key,
    required this.value,
    this.style,
    this.compact = false,
    this.duration = AppDurations.slow,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) {
        // Whole numbers while counting, the exact value once settled.
        final shown = (v - value).abs() < 0.01 ? value : v.roundToDouble();
        return Text(
          compact ? CurrencyFormatter.compact(shown) : CurrencyFormatter.format(shown),
          style: style,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}

/// Integer that counts smoothly (order counts, item counts).
class AnimatedCount extends StatelessWidget {
  final int value;
  final TextStyle? style;
  final String suffix;

  const AnimatedCount({super.key, required this.value, this.style, this.suffix = ''});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.toDouble()),
      duration: AppDurations.slow,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('${v.round()}$suffix', style: style, maxLines: 1),
    );
  }
}
