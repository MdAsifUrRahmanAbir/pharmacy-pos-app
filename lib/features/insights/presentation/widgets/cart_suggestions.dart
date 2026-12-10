import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../common_models/product_model.dart';
import '../../data/insights_providers.dart';

/// "Customers also buy": up to 3 products often sold with what is in the
/// cart, from this shop's own recent invoices. Shows nothing when there is
/// no clear pattern.
class CartSuggestions extends ConsumerWidget {
  final Iterable<String> cartProductIds;
  final ValueChanged<ProductModel> onAdd;

  const CartSuggestions({super.key, required this.cartProductIds, required this.onAdd});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(cartSuggestionsProvider(cartKey(cartProductIds)));
    if (products.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.smd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, size: AppSizes.iconSm, color: AppColors.primary),
              const SizedBox(width: AppSizes.xs),
              Text(AppStrings.insAlsoBuy, style: AppTextStyles.label.copyWith(color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.sm,
            children: [
              for (final p in products)
                PillChip(
                  label: '${p.name} · ${CurrencyFormatter.format(p.price)}',
                  icon: Icons.add_rounded,
                  compact: true,
                  selected: false,
                  onTap: () => onAdd(p),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
