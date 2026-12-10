import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/search_field.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../common_models/product_model.dart';
import '../../../products/data/repositories/products_repository.dart';

/// Search-and-tap list of products that have stock to remove. Pops with
/// the chosen product.
///
/// Watches the live catalog itself, so it works even when the products
/// weren't loaded yet when the form was opened.
class ProductPickerSheet extends ConsumerStatefulWidget {
  const ProductPickerSheet({super.key});

  /// Products a loss can be recorded for, filtered by [query] — the same
  /// match as the Sell screen (name, barcode, category).
  static List<ProductModel> filter(List<ProductModel> products, String query) {
    final q = query.trim().toLowerCase();
    return products
        .where((p) => p.trackStock && p.stock > 0.0001)
        .where((p) => p.matches(q))
        .toList();
  }

  @override
  ConsumerState<ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends ConsumerState<ProductPickerSheet> {
  static const int _maxShown = 40;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(productsStreamProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SearchField(hint: AppStrings.searchTrackedProducts, onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSizes.sm),
        ...async.when(
          loading: () => const [
            Padding(
              padding: EdgeInsets.all(AppSizes.xl),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (e, _) => [ErrorState(error: e, onRetry: () => ref.invalidate(productsStreamProvider))],
          data: (products) {
            final stocked = ProductPickerSheet.filter(products, '');
            if (stocked.isEmpty) {
              return const [
                EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: AppStrings.noStockToRemove,
                  message: AppStrings.noStockToRemoveHint,
                ),
              ];
            }
            final matches = ProductPickerSheet.filter(stocked, _query);
            if (matches.isEmpty) return const [EmptyState(icon: Icons.search_off_rounded, title: AppStrings.noMatches)];
            return [
              for (final p in matches.take(_maxShown)) _tile(p),
              if (matches.length > _maxShown)
                Padding(
                  padding: const EdgeInsets.only(top: AppSizes.sm),
                  child: Text(
                    AppStrings.searchToSeeMore(matches.length - _maxShown),
                    style: AppTextStyles.caption,
                    textAlign: TextAlign.center,
                  ),
                ),
            ];
          },
        ),
      ],
    );
  }

  Widget _tile(ProductModel p) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(p.name, style: AppTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      '${AppStrings.stock}: ${CurrencyFormatter.qty(p.stock)} ${p.unit}'
      '${p.hasExpiredStock ? ' · ${AppStrings.expired}: ${CurrencyFormatter.qty(p.expiredQty)}' : ''}',
      style: AppTextStyles.caption.copyWith(color: p.hasExpiredStock ? AppColors.error : null),
    ),
    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
    onTap: () => Navigator.of(context).pop(p),
  );
}
