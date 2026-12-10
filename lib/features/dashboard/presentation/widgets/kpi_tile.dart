import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';

/// One key number on the home screen: small icon tile and upper-case
/// label on top, the value, and an optional caption. [tone] colors the
/// icon (and the caption when [alert]).
class KpiTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? caption;
  final Color tone;
  final bool alert;
  final VoidCallback? onTap;

  const KpiTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.caption,
    this.tone = AppColors.primary,
    this.alert = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      height: AppSizes.kpiTileHeight,
      padding: const EdgeInsets.all(AppSizes.smd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBubble(icon: icon, color: tone, size: AppSizes.smallCircleButton - AppSizes.sm),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: Text(label.toUpperCase(), style: AppTextStyles.overline, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              if (onTap != null) const Icon(Icons.chevron_right_rounded, size: AppSizes.iconSm, color: AppColors.textHint),
            ],
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppTextStyles.titleBold.copyWith(fontSize: AppSizes.fontXl), maxLines: 1),
          ),
          if (caption != null)
            Text(
              caption!,
              style: AppTextStyles.caption.copyWith(
                fontSize: AppSizes.fontXs,
                color: alert ? AppColors.warning : null,
                fontWeight: alert ? FontWeight.w600 : null,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}
