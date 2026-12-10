import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/utility/tap_scale.dart';

class AttentionItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool alert;
  final VoidCallback onTap;

  const AttentionItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.alert,
    required this.onTap,
  });
}

/// One card listing the things to check today (low stock, dues…), each
/// row with a status-colored icon: amber when it needs action, green when
/// all is well.
class AttentionCard extends StatelessWidget {
  final List<AttentionItem> items;

  const AttentionCard({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: AppSizes.md, endIndent: AppSizes.md),
            _Row(item: items[i]),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final AttentionItem item;
  const _Row({required this.item});

  @override
  Widget build(BuildContext context) {
    final tone = item.alert ? AppColors.warning : AppColors.success;
    return TapScale(
      onTap: item.onTap,
      pressedScale: 0.98,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.smd),
        child: Row(
          children: [
            IconBubble(icon: item.icon, color: tone, size: AppSizes.iconBubbleSm),
            const SizedBox(width: AppSizes.smd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: AppTextStyles.titleBold.copyWith(fontSize: AppSizes.fontMd)),
                  Text(
                    item.subtitle,
                    style: AppTextStyles.caption.copyWith(
                      color: item.alert ? AppColors.warning : null,
                      fontWeight: item.alert ? FontWeight.w600 : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}
