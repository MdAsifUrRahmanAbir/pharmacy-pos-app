import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/avatar_circle.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../common_models/customer_model.dart';

/// Who is buying. Walk-in by default; tap to pick or add a customer.
class CustomerSelectorCard extends StatelessWidget {
  final CustomerModel? customer;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const CustomerSelectorCard({super.key, required this.customer, required this.onTap, this.onClear});

  @override
  Widget build(BuildContext context) {
    final c = customer;
    return AppCard(
      onTap: onTap,
      selected: c != null,
      padding: const EdgeInsets.all(AppSizes.smd),
      child: Row(
        children: [
          if (c == null)
            const IconBubble(icon: Icons.person_outline_rounded, size: AppSizes.avatar)
          else
            AvatarCircle(name: c.name),
          const SizedBox(width: AppSizes.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c?.name ?? AppStrings.walkInCustomer, style: AppTextStyles.title),
                Text(
                  c == null
                      ? AppStrings.tapToSelectCustomer
                      : c.hasDue
                          ? '${c.phone} · ${AppStrings.due} ${CurrencyFormatter.format(c.totalDue)}'
                          : c.phone,
                  style: AppTextStyles.caption.copyWith(color: c != null && c.hasDue ? AppColors.warning : null),
                ),
              ],
            ),
          ),
          if (c != null && onClear != null)
            IconButton(
              onPressed: onClear,
              icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
            )
          else
            const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
        ],
      ),
    );
  }
}
