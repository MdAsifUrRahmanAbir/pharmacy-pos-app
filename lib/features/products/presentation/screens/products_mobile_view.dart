import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/session/access_guard.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/pill_button.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/search_field.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../routes/route_names.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/stock_loss_model.dart';
import '../../../sell/presentation/controllers/sell_filter_controller.dart';
import '../../../stock_losses/presentation/controllers/stock_losses_controller.dart';
import '../../../suppliers/data/repositories/suppliers_repository.dart';
import '../../data/repositories/products_repository.dart';
import '../widgets/product_list_row.dart';
import '../widgets/stock_adjust_sheet.dart';

/// Products tab: searchable, filterable stock list.
class ProductsMobileView extends ConsumerWidget {
  const ProductsMobileView({super.key});

  void _adjustStock(BuildContext context, WidgetRef ref, ProductModel p) {
    if (!AccessGuard.canManage(context, ref)) return;
    if (!p.trackStock) {
      context.push(RouteNames.productForm, extra: p);
      return;
    }
    CustomBottomSheet.show<void>(
      context,
      title: AppStrings.adjustStock,
      child: StockAdjustSheet(
        product: p,
        onAdd: (qty, expiry, purchase) async {
          final suppliers = ref.read(suppliersRepositoryProvider);
          await ref.read(productsRepositoryProvider).addStock(
                p,
                qty,
                expiry: expiry,
                // Bought from a supplier: their balance moves in the same commit.
                also: purchase == null || purchase.isEmpty
                    ? null
                    : (batch, id) => suppliers.writePurchase(
                          batch,
                          purchase,
                          productId: id,
                          productName: p.name,
                          qty: qty,
                          unit: p.unit,
                        ),
              );
          if (context.mounted) CustomSnackBar.success(context, AppStrings.stockUpdated);
        },
        onRemove: (qty, reason) async {
          if (reason == null) {
            await ref.read(productsRepositoryProvider).removeStock(p, qty);
          } else {
            await recordStockLoss(ref, product: p, qty: qty, reason: reason);
          }
          if (context.mounted) {
            CustomSnackBar.success(context, reason == null ? AppStrings.stockUpdated : AppStrings.lossRecorded);
          }
        },
        // Recorded under Damage & waste (expired lots first).
        onWriteOffExpired: () async {
          await recordStockLoss(ref, product: p, qty: p.expiredQty, reason: StockLossReason.expired);
          if (context.mounted) CustomSnackBar.success(context, AppStrings.expiredWrittenOff);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsStreamProvider);
    final filter = ref.watch(productsFilterProvider);
    final filterCtrl = ref.read(productsFilterProvider.notifier);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.products,
            count: productsAsync.value?.length ?? 0,
            showBack: false,
            actions: [
              // Cashiers and staff see the catalog read-only.
              if (ref.watch(canManageShopProvider))
                PillButton(
                  label: AppStrings.add,
                  icon: Icons.add_rounded,
                  onTap: () { if (AccessGuard.canManage(context, ref)) context.push(RouteNames.productForm); },
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.md),
            child: SearchField(hint: AppStrings.searchProductsHint, onChanged: filterCtrl.setQuery),
          ),
          Expanded(
            child: productsAsync.when(
              loading: () => const SkeletonList(itemHeight: AppSizes.productRowHeight),
              error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(productsStreamProvider)),
              data: (products) {
                if (products.isEmpty) {
                  return EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: AppStrings.noProductsTitle,
                    message: AppStrings.noProductsMessage,
                    actionLabel: AppStrings.addProduct,
                    onAction: () { if (AccessGuard.canManage(context, ref)) context.push(RouteNames.productForm); },
                  );
                }
                final categories = ProductFilter.categoriesOf(products, includeLowStock: true);
                final visible = filter.apply(products);
                return LayoutBuilder(
                  builder: (context, constraints) {
                    // One row per medicine on phones; 2–3 side by side on tablets.
                    final columns = (constraints.maxWidth / 360).floor().clamp(1, 3);
                    return CustomScrollView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: AppSizes.md),
                            child: PillChipBar(
                              options: categories,
                              selected: categories.contains(filter.category) ? filter.category : AppStrings.all,
                              onSelected: filterCtrl.setCategory,
                              iconFor: (o) => switch (o) {
                                AppStrings.lowStock => Icons.warning_amber_rounded,
                                AppStrings.expiringFilter => Icons.event_busy_outlined,
                                _ => null,
                              },
                            ),
                          ),
                        ),
                        if (visible.isEmpty)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: EmptyState(icon: Icons.search_off_rounded, title: AppStrings.noMatches),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(AppSizes.mdl, 0, AppSizes.mdl, AppSizes.xl),
                            sliver: SliverGrid(
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisSpacing: AppSizes.sm,
                                crossAxisSpacing: AppSizes.sm,
                                mainAxisExtent: AppSizes.productRowHeight,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, i) {
                                  final p = visible[i];
                                  return FadeSlideIn(
                                    key: ValueKey(p.id),
                                    index: i,
                                    child: ProductListRow(
                                      product: p,
                                      onTap: () { if (AccessGuard.canManage(context, ref)) context.push(RouteNames.productForm, extra: p); },
                                      onLongPress: () => _adjustStock(context, ref, p),
                                    ),
                                  );
                                },
                                childCount: visible.length,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
