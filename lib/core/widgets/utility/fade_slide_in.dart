import 'package:flutter/material.dart';

import '../../constants/app_durations.dart';

/// Fades + slides its child up on first build. Pass [index] inside lists
/// and grids for a gentle stagger.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  final double offsetY;
  final Duration duration;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offsetY = 0.08,
    this.duration = AppDurations.slow,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _curve =
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    final delay = AppDurations.stagger * widget.index.clamp(0, 10);
    Future.delayed(delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween<Offset>(begin: Offset(0, widget.offsetY), end: Offset.zero).animate(_curve),
        child: widget.child,
      ),
    );
  }
}
