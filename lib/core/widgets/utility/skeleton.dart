import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_durations.dart';
import '../../constants/app_sizes.dart';

/// Shimmering placeholder block shown while Firestore streams load.
class SkeletonBox extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;

  const SkeletonBox({
    super.key,
    required this.height,
    this.width,
    this.radius = AppSizes.radiusCard,
  });

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppDurations.shimmer)..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1 + 2 * t - 1, 0),
              end: Alignment(-1 + 2 * t + 1, 0),
              colors: const [AppColors.shimmerBase, AppColors.shimmerHighlight, AppColors.shimmerBase],
            ),
          ),
        );
      },
    );
  }
}

/// A column/grid of skeleton cards.
class SkeletonList extends StatelessWidget {
  final int count;
  final double itemHeight;
  final bool grid;
  final EdgeInsetsGeometry padding;

  const SkeletonList({
    super.key,
    this.count = 6,
    this.itemHeight = 76,
    this.grid = false,
    this.padding = const EdgeInsets.all(AppSizes.md),
  });

  @override
  Widget build(BuildContext context) {
    if (grid) {
      return GridView.builder(
        padding: padding,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: AppSizes.smd,
          crossAxisSpacing: AppSizes.smd,
          mainAxisExtent: AppSizes.productCardHeight,
        ),
        itemCount: count,
        itemBuilder: (_, _) => const SkeletonBox(height: AppSizes.productCardHeight),
      );
    }
    return ListView.separated(
      padding: padding,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: AppSizes.smd),
      itemBuilder: (_, _) => SkeletonBox(height: itemHeight),
    );
  }
}
