import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/session/access_guard.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/search_field.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/fly_to_cart.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../routes/route_names.dart';
import '../../../barcode_scanner/presentation/screens/barcode_scanner_screen.dart';
import '../../../common_models/product_model.dart';
import '../../../products/data/repositories/products_repository.dart';
import '../../data/repositories/held_sales_repository.dart';
import '../controllers/cart_controller.dart';
import '../controllers/sell_filter_controller.dart';
import '../widgets/cart_bar.dart';
import '../widgets/custom_item_sheet.dart';
import '../widgets/held_sales_sheet.dart';
import '../widgets/line_edit_sheet.dart';
import '../widgets/pos_product_row.dart';
import '../widgets/sell_header.dart';

/// POS counter: search / scan / tap medicines into the bill, then check out.
/// The tablet layout sets [showCartBar] to false and shows the bill in a
/// side panel instead.
class SellMobileView extends ConsumerStatefulWidget {
  final bool showCartBar;

  const SellMobileView({super.key, this.showCartBar = true});

  @override
  ConsumerState<SellMobileView> createState() => _SellMobileViewState();
}

class _SellMobileViewState extends ConsumerState<SellMobileView> {
  final GlobalKey _cartIconKey = GlobalKey();

  CartController get _cart => ref.read(cartControllerProvider.notifier);

  void _showAddResult(AddResult result, ProductModel p) {
    switch (result) {
      case AddResult.added:
        break;
      case AddResult.outOfStock:
        CustomSnackBar.error(context, '${p.name} ${AppStrings.isOutOfStock}');
      case AddResult.expired:
        CustomSnackBar.error(context, '${p.name}: ${AppStrings.onlyExpiredStock}');
      case AddResult.limitReached:
        CustomSnackBar.error(context, '${AppStrings.onlyInStock} ${CurrencyFormatter.qty(p.sellableStock)} ${p.unit}');
    }
  }

  void _addFromTap(ProductModel product, BuildContext origin) {
    if (!widget.showCartBar) {
      // Tablet: the bill panel is right there — no fly-to-cart needed.
      final result = _cart.addProduct(product);
      if (result == AddResult.added) {
        HapticFeedback.selectionClick();
      } else {
        HapticFeedback.heavyImpact();
        _showAddResult(result, product);
      }
      return;
    }
    final result = _cart.addProduct(product, bump: false);
    if (result == AddResult.added) {
      HapticFeedback.selectionClick();
      FlyToCart.run(context: context, from: origin, targetKey: _cartIconKey, onArrived: _cart.bump);
    } else {
      HapticFeedback.heavyImpact();
      _showAddResult(result, product);
    }
  }

  void _editQty(ProductModel product) {
    final cart = ref.read(cartControllerProvider);
    final inCart = cart.qtyOf(product.id);
    CustomBottomSheet.show<void>(
      context,
      child: LineEditSheet(
        name: product.name,
        unit: product.unit,
        qty: inCart > 0 ? inCart : 1,
        price: product.price,
        maxQty: product.trackStock ? product.sellableStock : null,
        onSave: (qty, price) {
          if (inCart > 0) {
            _cart.setQty(product.id, qty);
          } else {
            final r = _cart.addProduct(product, qty: qty);
            if (r != AddResult.added) {
              _showAddResult(r, product);
              return;
            }
          }
          _cart.setPrice(product.id, price);
        },
      ),
    );
  }

  Future<void> _scan() async {
    await BarcodeScannerScreen.scanContinuous(
      context,
      onCode: (code) {
        final products = ref.read(productsStreamProvider).value ?? const <ProductModel>[];
        ProductModel? match;
        for (final p in products) {
          if (p.barcode == code) {
            match = p;
            break;
          }
        }
        if (match == null) return null;
        return switch (_cart.addProduct(match)) {
          AddResult.added => ('${AppStrings.added} ${match.name}', true),
          AddResult.outOfStock => ('${match.name} ${AppStrings.isOutOfStock}', false),
          AddResult.expired => ('${match.name}: ${AppStrings.onlyExpiredStock}', false),
          AddResult.limitReached => (
            '${AppStrings.onlyInStock} ${CurrencyFormatter.qty(match.sellableStock)} ${match.unit}',
            false,
          ),
        };
      },
    );
  }

  void _customItem() {
    CustomBottomSheet.show<void>(
      context,
      title: AppStrings.customItem,
      child: CustomItemSheet(
        onAdd: (name, price, qty) => _cart.addCustomItem(name: name, price: price, qty: qty),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsStreamProvider);
    final filter = ref.watch(sellFilterProvider);
    final cart = ref.watch(cartControllerProvider);
    final hasHeld = ref.watch(heldSalesStreamProvider.select((h) => h.value?.isNotEmpty ?? false));

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              // One row per medicine on phones; 2–3 side by side on tablets.
              final columns = (constraints.maxWidth / 360).floor().clamp(1, 3);
              return CustomScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: SellHeader(
                      onScan: _scan,
                      onCustomItem: _customItem,
                      onHeldSales: () => HeldSaleActions.openList(context, ref),
                      hasHeld: hasHeld,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.sm, AppSizes.mdl, AppSizes.md),
                      child: SearchField(
                        hint: AppStrings.searchProductsHint,
                        onChanged: ref.read(sellFilterProvider.notifier).setQuery,
                      ),
                    ),
                  ),
                  ...productsAsync.when<List<Widget>>(
                    loading: () => [
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSizes.mdl),
                        sliver: SliverList.separated(
                          itemCount: 6,
                          separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                          itemBuilder: (_, _) => const SkeletonBox(height: AppSizes.productRowHeight),
                        ),
                      ),
                    ],
                    error: (e, _) => [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: ErrorState(error: e, onRetry: () => ref.invalidate(productsStreamProvider)),
                      ),
                    ],
                    data: (products) {
                      if (products.isEmpty) {
                        return [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: EmptyState(
                              icon: Icons.inventory_2_outlined,
                              title: AppStrings.noProductsTitle,
                              message: AppStrings.noProductsSellMessage,
                              actionLabel: AppStrings.addProduct,
                              onAction: () {
                                if (AccessGuard.canManage(context, ref)) context.push(RouteNames.productForm);
                              },
                            ),
                          ),
                        ];
                      }
                      final categories = ProductFilter.categoriesOf(products);
                      final visible = filter.apply(products);
                      return [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: AppSizes.md),
                            child: PillChipBar(
                              options: categories,
                              selected: categories.contains(filter.category) ? filter.category : AppStrings.all,
                              onSelected: ref.read(sellFilterProvider.notifier).setCategory,
                            ),
                          ),
                        ),
                        if (visible.isEmpty)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.only(top: AppSizes.xl),
                              child: EmptyState(icon: Icons.search_off_rounded, title: AppStrings.noMatches),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSizes.mdl),
                            sliver: SliverGrid(
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisSpacing: AppSizes.sm,
                                crossAxisSpacing: AppSizes.sm,
                                mainAxisExtent: AppSizes.productRowHeight,
                              ),
                              delegate: SliverChildBuilderDelegate((context, i) {
                                final p = visible[i];
                                return FadeSlideIn(
                                  key: ValueKey(p.id),
                                  index: i,
                                  child: PosProductRow(
                                    product: p,
                                    qtyInCart: cart.qtyOf(p.id),
                                    onAdd: (origin) => _addFromTap(p, origin),
                                    onLongPress: () => _editQty(p),
                                  ),
                                );
                              }, childCount: visible.length),
                            ),
                          ),
                      ];
                    },
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(height: widget.showCartBar ? AppSizes.cartBarHeight + AppSizes.lg : AppSizes.lg),
                  ),
                ],
              );
            },
          ),
          if (widget.showCartBar)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: CartBar(
                cart: cart,
                iconKey: _cartIconKey,
                onCheckout: () {
                  if (AccessGuard.canWrite(context, ref)) context.push(RouteNames.checkout);
                },
              ),
            ),
        ],
      ),
    );
  }
}
