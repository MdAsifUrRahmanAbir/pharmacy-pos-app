import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';

class QuickAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const QuickAction({required this.icon, required this.label, required this.onTap});
}

/// Shortcut tiles in a grid: 3 per row on phones, 6 on wide screens. The
/// first action is solid teal so the main job (a new bill) stands out.
class QuickActionGrid extends StatelessWidget {
  final List<QuickAction> actions;

  const QuickActionGrid({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth > 560 ? 6 : 3;
        return GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: AppSizes.sm,
            crossAxisSpacing: AppSizes.sm,
            mainAxisExtent: AppSizes.kpiTileHeight - AppSizes.sm,
          ),
          itemCount: actions.length,
          itemBuilder: (context, i) {
            final a = actions[i];
            final main = i == 0;
            return AppCard(
              onTap: a.onTap,
              color: main ? AppColors.primary : AppColors.surface,
              selected: main,
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.xs, vertical: AppSizes.smd - 5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconBubble(
                    icon: a.icon,
                    size: AppSizes.iconBubbleSm,
                    color: main ? AppColors.textOnPrimary : AppColors.primary,
                    background: main ? AppColors.onPrimaryOverlay : null,
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Text(
                    a.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(
                      color: main ? AppColors.textOnPrimary : AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
