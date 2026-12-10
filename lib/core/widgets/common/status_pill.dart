import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';

enum StatusTone { success, warning, error, info, neutral }

/// Tiny colored label — "Paid", "Due", "Low stock", "Inactive".
class StatusPill extends StatelessWidget {
  final String label;
  final StatusTone tone;

  const StatusPill({super.key, required this.label, this.tone = StatusTone.info});

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (tone) {
      StatusTone.success => (AppColors.success, AppColors.successSoft),
      StatusTone.warning => (AppColors.warning, AppColors.warningSoft),
      StatusTone.error => (AppColors.error, AppColors.errorSoft),
      StatusTone.info => (AppColors.primary, AppColors.primarySoft),
      StatusTone.neutral => (AppColors.textSecondary, AppColors.background),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.sm, vertical: AppSizes.xxs + 1),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: AppSizes.fontXs, fontWeight: FontWeight.w600),
      ),
    );
  }
}
