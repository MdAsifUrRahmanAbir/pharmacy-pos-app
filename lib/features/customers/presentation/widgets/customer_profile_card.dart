import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/avatar_circle.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';
import '../../../common_models/customer_model.dart';

/// Big avatar, name, contact info and a call button.
class CustomerProfileCard extends StatelessWidget {
  final CustomerModel customer;
  final VoidCallback onCall;

  const CustomerProfileCard({super.key, required this.customer, required this.onCall});

  @override
  Widget build(BuildContext context) {
    final c = customer;
    return AppCard(
      child: Row(
        children: [
          AvatarCircle(name: c.name, size: AppSizes.avatarLg),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.name, style: AppTextStyles.titleBold.copyWith(fontSize: AppSizes.fontXl)),
                const SizedBox(height: AppSizes.xxs),
                Text(c.phone, style: AppTextStyles.bodySecondary),
                if (c.email.isNotEmpty) Text(c.email, style: AppTextStyles.caption),
                if (c.address.isNotEmpty) Text(c.address, style: AppTextStyles.caption),
                if (c.lastPurchaseAt != null)
                  Text(
                    '${AppStrings.lastVisit}: ${DateFormatter.relativeDay(c.lastPurchaseAt!)}',
                    style: AppTextStyles.caption,
                  ),
              ],
            ),
          ),
          CircleIconButton(
            icon: Icons.call_rounded,
            background: AppColors.successSoft,
            iconColor: AppColors.success,
            onTap: onCall,
            tooltip: AppStrings.call,
          ),
        ],
      ),
    );
  }
}
