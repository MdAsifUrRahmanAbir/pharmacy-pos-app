import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';

/// Picks the phone or tablet layout by available width.
class Responsive extends StatelessWidget {
  final Widget mobile;
  final Widget tablet;

  const Responsive({super.key, required this.mobile, required this.tablet});

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= AppSizes.mobileBreakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AppSizes.mobileBreakpoint) return tablet;
        return mobile;
      },
    );
  }
}
