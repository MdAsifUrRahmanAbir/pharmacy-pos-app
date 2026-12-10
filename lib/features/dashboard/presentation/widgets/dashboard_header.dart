import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_info.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/avatar_circle.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';

/// "Hi Henry" row from the design: shop logo avatar (the app logo until
/// the shop sets its own), greeting, and the round search / bell buttons.
/// The bell shows a dot when stock is low.
class DashboardHeader extends StatelessWidget {
  final String name;
  final Uint8List? logo;
  final bool hasAlerts;
  final VoidCallback onSearch;
  final VoidCallback onAlerts;

  const DashboardHeader({
    super.key,
    required this.name,
    this.logo,
    required this.hasAlerts,
    required this.onSearch,
    required this.onAlerts,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AvatarCircle(
          name: name.isEmpty ? AppInfo.appName : name,
          bytes: logo,
          assetPath: AppInfo.logoAsset,
        ),
        const SizedBox(width: AppSizes.smd),
        Expanded(
          child: Text(
            name.isEmpty ? AppStrings.hiThere : '${AppStrings.hi} $name',
            style: AppTextStyles.title.copyWith(fontSize: AppSizes.fontXl, fontWeight: FontWeight.w400),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        CircleIconButton(icon: Icons.search_rounded, onTap: onSearch, tooltip: AppStrings.search),
        const SizedBox(width: AppSizes.smd),
        CircleIconButton(
          icon: Icons.notifications_none_rounded,
          onTap: onAlerts,
          showDot: hasAlerts,
          tooltip: AppStrings.alerts,
        ),
      ],
    );
  }
}
