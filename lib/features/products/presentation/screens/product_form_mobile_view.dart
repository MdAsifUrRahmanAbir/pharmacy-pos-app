import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/session/access_guard.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';
import '../../../../core/widgets/utility/confirm_dialog.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/supplier_transaction_model.dart';
import '../../../sell/presentation/controllers/sell_filter_controller.dart';
import '../../../suppliers/data/repositories/suppliers_repository.dart';
import '../../data/repositories/products_repository.dart';
import '../widgets/product_form.dart';

class ProductFormMobileView extends ConsumerWidget {
  final ProductModel? product;

  const ProductFormMobileView({super.key, this.product});

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    if (!AccessGuard.canManage(context, ref)) return;
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteProductTitle,
      message: '${product!.name} ${AppStrings.deleteProductMessage}',
    );
    if (!ok) return;
    try {
      await ref.read(productsRepositoryProvider).deleteProduct(product!.id);
      if (!context.mounted) return;
      CustomSnackBar.success(context, AppStrings.productDeleted);
      context.pop();
    } catch (e) {
      if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  /// Records [purchase] in the same commit as the product / stock write.
  AlsoWrite? _purchaseWrite(WidgetRef ref, SupplierPurchase? purchase, ProductModel product, double qty) {
    if (purchase == null || purchase.isEmpty) return null;
    final suppliers = ref.read(suppliersRepositoryProvider);
    return (batch, productId) => suppliers.writePurchase(
          batch,
          purchase,
          productId: productId,
          productName: product.name,
          qty: qty,
          unit: product.unit,
        );
  }

  Future<void> _addAsLots(
    BuildContext context,
    WidgetRef ref,
    ProductModel existing,
    ProductModel draft,
    SupplierPurchase? purchase,
  ) async {
    if (!AccessGuard.canManage(context, ref)) return;
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.barcodeExistsTitle,
      message: '"${existing.name}" ${AppStrings.barcodeExistsMessage}',
      confirmLabel: AppStrings.addAsNewLot,
    );
    if (!ok || !context.mounted) return;
    if (!existing.trackStock || draft.stockBatches.isEmpty) {
      CustomSnackBar.error(context, AppStrings.errNothingToAdd);
      return;
    }
    final repo = ref.read(productsRepositoryProvider);
    var current = existing;
    // The whole delivery is one purchase: recorded with the first lot.
    var also = _purchaseWrite(ref, purchase, existing, draft.stock);
    for (final lot in draft.stockBatches) {
      await repo.addStock(current, lot.qty, expiry: lot.expiryDate, also: also);
      also = null;
      // Keep the local copy in step so lots with the same date merge.
      final lots = [...current.stockBatches];
      final i = lots.indexWhere((b) => b.sameExpiryAs(lot.expiryDate));
      if (i >= 0) {
        lots[i] = lots[i].copyWith(qty: lots[i].qty + lot.qty);
      } else {
        lots.add(lot);
      }
      current = current.copyWith(stock: current.stock + lot.qty, batches: lots);
    }
    if (!context.mounted) return;
    CustomSnackBar.success(context, '${AppStrings.stockAddedTo} ${existing.name}');
    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEdit = product != null;
    final products = ref.watch(productsStreamProvider).value ?? const [];
    final categories = ProductFilter.categoriesOf(products).skip(1).toList();

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: isEdit ? AppStrings.editProduct : AppStrings.addProduct,
            actions: [
              if (isEdit)
                CircleIconButton(
                  icon: Icons.delete_outline_rounded,
                  iconColor: AppColors.error,
                  onTap: () => _delete(context, ref),
                  tooltip: AppStrings.delete,
                ),
            ],
          ),
          Expanded(
            child: ProductForm(
              initial: product,
              existingCategories: categories,
              onSubmit: (p, purchase) async {
                if (!AccessGuard.canManage(context, ref)) return;
                final repo = ref.read(productsRepositoryProvider);
                try {
                  if (isEdit) {
                    await repo.updateProduct(p);
                  } else {
                    // Same barcode already in the catalog → this is a new
                    // delivery of that product, possibly with a different
                    // expiry date: offer to add it as new lot(s) instead.
                    final existing = await repo.findByBarcode(p.barcode);
                    if (existing != null && context.mounted) {
                      await _addAsLots(context, ref, existing, p, purchase);
                      return;
                    }
                    await repo.addProduct(p, also: _purchaseWrite(ref, purchase, p, p.stock));
                  }
                  if (!context.mounted) return;
                  CustomSnackBar.success(context, isEdit ? AppStrings.productUpdated : AppStrings.productAdded);
                  context.pop();
                } catch (e) {
                  if (context.mounted) CustomSnackBar.error(context, getErrorMessage(e));
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
