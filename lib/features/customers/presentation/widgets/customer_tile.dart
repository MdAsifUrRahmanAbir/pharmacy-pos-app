import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/avatar_circle.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../common_models/customer_model.dart';

/// Customer row: avatar, name, phone, and due / spent on the right.
class CustomerTile extends StatelessWidget {
  final CustomerModel customer;
  final VoidCallback onTap;
  final bool selected;

  const CustomerTile({super.key, required this.customer, required this.onTap, this.selected = false});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      selected: selected,
      padding: const EdgeInsets.all(AppSizes.smd),
      child: Row(
        children: [
          AvatarCircle(name: customer.name),
          const SizedBox(width: AppSizes.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(customer.name, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(customer.phone, style: AppTextStyles.caption),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (customer.hasDue)
                StatusPill(
                  label: '${AppStrings.due} ${CurrencyFormatter.format(customer.totalDue)}',
                  tone: StatusTone.warning,
                )
              else
                Text(CurrencyFormatter.compact(customer.totalSpent), style: AppTextStyles.label),
              const SizedBox(height: AppSizes.xxs),
              Text('${customer.visits} ${AppStrings.visits}', style: AppTextStyles.caption),
            ],
          ),
        ],
      ),
    );
  }
}
