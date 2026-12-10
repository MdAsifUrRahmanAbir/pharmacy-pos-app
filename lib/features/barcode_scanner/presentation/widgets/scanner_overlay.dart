import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';

/// Dims everything except a rounded scan window and runs an animated
/// scan line inside it.
class ScannerOverlay extends StatefulWidget {
  const ScannerOverlay({super.key});

  @override
  State<ScannerOverlay> createState() => _ScannerOverlayState();
}

class _ScannerOverlayState extends State<ScannerOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _line =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, c) {
          const side = AppSizes.scannerWindow;
          final rect = Rect.fromCenter(
            center: Offset(c.maxWidth / 2, c.maxHeight * 0.42),
            width: side,
            height: side * 0.72,
          );
          return Stack(
            children: [
              CustomPaint(size: Size(c.maxWidth, c.maxHeight), painter: _HolePainter(rect)),
              AnimatedBuilder(
                animation: _line,
                builder: (context, _) {
                  final y = rect.top + AppSizes.smd + (rect.height - AppSizes.smd * 2) * _line.value;
                  return Positioned(
                    left: rect.left + AppSizes.md,
                    width: rect.width - AppSizes.md * 2,
                    top: y,
                    child: Container(
                      height: AppSizes.xxs,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                        boxShadow: [
                          BoxShadow(color: AppColors.primary.withValues(alpha: 0.6), blurRadius: 12),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HolePainter extends CustomPainter {
  final Rect window;
  _HolePainter(this.window);

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(window, const Radius.circular(AppSizes.radiusCard));
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, Paint()..color = AppColors.scrim);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.scannerFrame
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppSizes.borderThick * 2,
    );
  }

  @override
  bool shouldRepaint(covariant _HolePainter old) => old.window != window;
}
