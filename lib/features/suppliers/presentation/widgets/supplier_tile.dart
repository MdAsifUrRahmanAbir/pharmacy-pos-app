import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/avatar_circle.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../common_models/supplier_model.dart';

/// Supplier row: avatar, name, company / phone, and due or advance.
class SupplierTile extends StatelessWidget {
  final SupplierModel supplier;
  final VoidCallback onTap;
  final bool selected;

  const SupplierTile({super.key, required this.supplier, required this.onTap, this.selected = false});

  @override
  Widget build(BuildContext context) {
    final s = supplier;
    return AppCard(
      onTap: onTap,
      selected: selected,
      padding: const EdgeInsets.all(AppSizes.smd),
      child: Row(
        children: [
          AvatarCircle(name: s.name),
          const SizedBox(width: AppSizes.smd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (s.subtitle.isNotEmpty)
                  Text(s.subtitle, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SupplierBalancePill(supplier: s),
              const SizedBox(height: AppSizes.xxs),
              Text(
                '${AppStrings.purchased} ${CurrencyFormatter.compact(s.totalPurchased)}',
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Due ৳500" (warning), "Advance ৳200" (info) or "Settled".
class SupplierBalancePill extends StatelessWidget {
  final SupplierModel supplier;

  const SupplierBalancePill({super.key, required this.supplier});

  @override
  Widget build(BuildContext context) {
    if (supplier.hasDue) {
      return StatusPill(
        label: '${AppStrings.due} ${CurrencyFormatter.format(supplier.due)}',
        tone: StatusTone.warning,
      );
    }
    if (supplier.hasAdvance) {
      return StatusPill(
        label: '${AppStrings.advance} ${CurrencyFormatter.format(supplier.advance)}',
        tone: StatusTone.info,
      );
    }
    return const StatusPill(label: AppStrings.settled, tone: StatusTone.success);
  }
}
