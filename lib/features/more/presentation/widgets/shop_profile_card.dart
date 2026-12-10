import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_info.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/avatar_circle.dart';
import '../../../../core/widgets/utility/tap_scale.dart';
import '../../../common_models/shop_settings_model.dart';

/// Blue shop identity card at the top of the More tab.
class ShopProfileCard extends StatelessWidget {
  final ShopSettingsModel shop;
  final VoidCallback? onTap; // null = read-only (staff)

  const ShopProfileCard({super.key, required this.shop, this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = shop.shopName.isEmpty ? AppStrings.yourShop : shop.shopName;
    return TapScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSizes.mdl),
        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(AppSizes.radiusCard)),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSizes.xxs),
              decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
              // The shop's own logo, else the app logo.
              child: AvatarCircle(
                name: name,
                bytes: shop.logoBytes,
                assetPath: AppInfo.logoAsset,
                size: AppSizes.avatarLg - AppSizes.sm,
              ),
            ),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: AppTextStyles.onPrimaryValue, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: AppSizes.xxs),
                  Text(
                    '${Catalog.emojiForBusiness(shop.businessType)}  ${shop.businessType}',
                    style: AppTextStyles.onPrimaryLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (shop.phone.isNotEmpty)
                    Text(shop.phone, style: AppTextStyles.onPrimaryLabel.copyWith(fontSize: AppSizes.fontSm)),
                ],
              ),
            ),
            if (onTap != null) const Icon(Icons.edit_outlined, color: AppColors.textOnPrimary),
          ],
        ),
      ),
    );
  }
}
