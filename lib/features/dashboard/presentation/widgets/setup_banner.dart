import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/icon_bubble.dart';

/// Shown until the shop name is set — receipts use it.
class SetupBanner extends StatelessWidget {
  final VoidCallback onTap;

  const SetupBanner({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      selected: true,
      padding: const EdgeInsets.all(AppSizes.md),
      child: const Row(
        children: [
          IconBubble(icon: Icons.storefront_rounded),
          SizedBox(width: AppSizes.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.setupShopTitle, style: AppTextStyles.titleBold),
                Text(AppStrings.setupShopMessage, style: AppTextStyles.caption),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.primary),
        ],
      ),
    );
  }
}
