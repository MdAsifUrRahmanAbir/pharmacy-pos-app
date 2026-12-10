import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';

/// Device-card from the design: icon bubble, faint mark icon, title,
/// subtitle, and a footer with a round arrow. [alert] tints the subtitle.
class OverviewCard extends StatelessWidget {
  final IconData icon;
  final IconData markIcon;
  final String title;
  final String subtitle;
  final String footer;
  final VoidCallback onTap;
  final bool alert;

  const OverviewCard({
    super.key,
    required this.icon,
    required this.markIcon,
    required this.title,
    required this.subtitle,
    required this.footer,
    required this.onTap,
    this.alert = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSizes.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBubble(icon: icon),
              const Spacer(),
              OutlineMarkIcon(icon: markIcon),
            ],
          ),
          const SizedBox(height: AppSizes.smd),
          Text(title, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: AppSizes.xxs),
          Text(
            subtitle,
            style: AppTextStyles.caption.copyWith(color: alert ? AppColors.warning : null),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Text(footer, style: AppTextStyles.body, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              Container(
                width: AppSizes.smallCircleButton,
                height: AppSizes.smallCircleButton,
                decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle),
                child: const Icon(Icons.arrow_outward_rounded, color: AppColors.primary, size: AppSizes.iconSm),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
