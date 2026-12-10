import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../theme/app_text_styles.dart';
import '../common/pill_button.dart';
import 'fade_slide_in.dart';

/// Friendly "nothing here yet" block with an optional call to action.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.xl),
        child: FadeSlideIn(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppSizes.successBadge,
                height: AppSizes.successBadge,
                decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                child: Icon(icon, size: AppSizes.iconXl, color: AppColors.primary),
              ),
              const SizedBox(height: AppSizes.mdl),
              Text(title, style: AppTextStyles.titleBold, textAlign: TextAlign.center),
              if (message != null) ...[
                const SizedBox(height: AppSizes.sm),
                Text(message!, style: AppTextStyles.bodySecondary, textAlign: TextAlign.center),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSizes.mdl),
                PillButton(label: actionLabel!, icon: Icons.add_rounded, onTap: onAction, filled: true),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
