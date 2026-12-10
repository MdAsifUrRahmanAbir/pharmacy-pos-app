import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_info.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/common/avatar_circle.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';
import '../../../../core/widgets/utility/animated_amount.dart';

/// Teal header band of the home screen: shop logo, name and date, the
/// search / alerts buttons, and today's sales total underneath. Runs under
/// the status bar, so it pads itself by the top inset.
class DashboardHeader extends StatelessWidget {
  final String name;
  final Uint8List? logo;
  final bool hasAlerts;
  final VoidCallback onSearch;
  final VoidCallback onAlerts;

  /// Today's sales; null while loading.
  final double? todaySales;
  final String summary;

  const DashboardHeader({
    super.key,
    required this.name,
    this.logo,
    required this.hasAlerts,
    required this.onSearch,
    required this.onAlerts,
    this.todaySales,
    this.summary = '',
  });

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    const onPrimary = TextStyle(color: AppColors.textOnPrimary);
    final muted = AppTextStyles.caption.copyWith(color: AppColors.textOnPrimaryMuted);

    return Container(
      color: AppColors.primary,
      padding: EdgeInsets.fromLTRB(AppSizes.mdl, top + AppSizes.md, AppSizes.mdl, AppSizes.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSizes.xxs),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: AvatarCircle(
                  name: name.isEmpty ? AppInfo.appName : name,
                  bytes: logo,
                  assetPath: AppInfo.logoAsset,
                  size: AppSizes.iconBubbleSm,
                ),
              ),
              const SizedBox(width: AppSizes.smd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? AppInfo.appName : name,
                      style: AppTextStyles.titleBold.merge(onPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text('${DateFormatter.weekday(DateTime.now())}, ${DateFormatter.shortDate(DateTime.now())}', style: muted),
                  ],
                ),
              ),
              CircleIconButton(
                icon: Icons.search_rounded,
                onTap: onSearch,
                tooltip: AppStrings.search,
                background: AppColors.onPrimaryOverlay,
                iconColor: AppColors.textOnPrimary,
              ),
              const SizedBox(width: AppSizes.sm),
              CircleIconButton(
                icon: Icons.notifications_none_rounded,
                onTap: onAlerts,
                showDot: hasAlerts,
                tooltip: AppStrings.alerts,
                background: AppColors.onPrimaryOverlay,
                iconColor: AppColors.textOnPrimary,
              ),
            ],
          ),
          const SizedBox(height: AppSizes.lg),
          Text(AppStrings.todaysSales.toUpperCase(), style: AppTextStyles.overline.copyWith(color: AppColors.textOnPrimaryMuted)),
          const SizedBox(height: AppSizes.xs),
          if (todaySales == null)
            Text('—', style: AppTextStyles.amountLarge.merge(onPrimary))
          else
            AnimatedAmount(value: todaySales!, style: AppTextStyles.amountLarge.merge(onPrimary)),
          if (summary.isNotEmpty) Text(summary, style: muted),
        ],
      ),
    );
  }
}
