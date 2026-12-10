import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';

/// Tablet layout helper: the phone layout, centered at a comfortable
/// reading width instead of stretched edge to edge.
class TabletFrame extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const TabletFrame({super.key, required this.child, this.maxWidth = AppSizes.contentMaxWidth});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }
}
