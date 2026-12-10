import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';

/// Animated success badge: a ring draws itself, then the tick strokes in,
/// with a soft pulse behind it.
class SuccessCheck extends StatefulWidget {
  const SuccessCheck({super.key});

  @override
  State<SuccessCheck> createState() => _SuccessCheckState();
}

class _SuccessCheckState extends State<SuccessCheck> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final pulse = Curves.easeOut.transform((_c.value * 1.4).clamp(0.0, 1.0));
        return SizedBox(
          width: AppSizes.successBadge * 1.5,
          height: AppSizes.successBadge * 1.5,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: AppSizes.successBadge * (1 + 0.45 * pulse),
                height: AppSizes.successBadge * (1 + 0.45 * pulse),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.success.withValues(alpha: 0.12 * (1 - pulse * 0.5)),
                ),
              ),
              Transform.scale(
                scale: Curves.elasticOut.transform(math.min(1.0, _c.value * 1.6)),
                child: Container(
                  width: AppSizes.successBadge,
                  height: AppSizes.successBadge,
                  decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
                  child: CustomPaint(painter: _TickPainter(Curves.easeOut.transform(((_c.value - 0.35) / 0.65).clamp(0.0, 1.0)))),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TickPainter extends CustomPainter {
  final double progress;
  _TickPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final w = size.width;
    final path = Path()
      ..moveTo(w * 0.28, w * 0.52)
      ..lineTo(w * 0.44, w * 0.67)
      ..lineTo(w * 0.73, w * 0.36);
    final metric = path.computeMetrics().first;
    final partial = metric.extractPath(0, metric.length * progress);
    canvas.drawPath(
      partial,
      Paint()
        ..color = AppColors.textOnPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppSizes.strokeBold
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TickPainter old) => old.progress != progress;
}
