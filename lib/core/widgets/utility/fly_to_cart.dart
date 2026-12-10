import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';

/// The "add to sale" flourish: a small blue bubble arcs from the tapped
/// product card into the cart bar, shrinking as it lands.
///
/// ```dart
/// FlyToCart.run(context: context, from: cardContext, targetKey: cartIconKey, icon: Icons.add);
/// ```
class FlyToCart {
  FlyToCart._();

  static void run({
    required BuildContext context,
    required BuildContext from,
    required GlobalKey targetKey,
    IconData icon = Icons.shopping_bag_rounded,
    VoidCallback? onArrived,
  }) {
    final overlay = Overlay.maybeOf(context);
    final fromBox = from.findRenderObject() as RenderBox?;
    final toBox = targetKey.currentContext?.findRenderObject() as RenderBox?;
    if (overlay == null || fromBox == null || toBox == null || !fromBox.attached || !toBox.attached) {
      onArrived?.call();
      return;
    }
    final start = fromBox.localToGlobal(fromBox.size.center(Offset.zero));
    final end = toBox.localToGlobal(toBox.size.center(Offset.zero));

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _FlyingBubble(
        start: start,
        end: end,
        icon: icon,
        onDone: () {
          entry.remove();
          onArrived?.call();
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _FlyingBubble extends StatefulWidget {
  final Offset start;
  final Offset end;
  final IconData icon;
  final VoidCallback onDone;

  const _FlyingBubble({required this.start, required this.end, required this.icon, required this.onDone});

  @override
  State<_FlyingBubble> createState() => _FlyingBubbleState();
}

class _FlyingBubbleState extends State<_FlyingBubble> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppDurations.flyToCart);

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Quadratic bezier with the control point lifted above both ends, so
  /// the bubble travels in a natural arc.
  Offset _point(double t) {
    final s = widget.start;
    final e = widget.end;
    final control = Offset((s.dx + e.dx) / 2, (s.dy < e.dy ? s.dy : e.dy) - 120);
    final u = 1 - t;
    return s * (u * u) + control * (2 * u * t) + e * (t * t);
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = Curves.easeInOutCubic.transform(_controller.value);
          final p = _point(t);
          final scale = 1.0 - 0.55 * t;
          const size = AppSizes.flyingDot;
          return Stack(
            children: [
              Positioned(
                left: p.dx - size / 2,
                top: p.dy - size / 2,
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: t > 0.92 ? (1 - t) / 0.08 : 1,
                    child: Container(
                      width: size,
                      height: size,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: AppColors.shadow, blurRadius: 12, offset: Offset(0, 4))],
                      ),
                      child: Icon(widget.icon, color: AppColors.textOnPrimary, size: AppSizes.iconSm),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
