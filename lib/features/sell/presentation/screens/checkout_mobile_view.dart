import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/session/access_guard.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';
import '../../../../core/widgets/common/form_section.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/confirm_dialog.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../routes/route_names.dart';
import '../../../common_models/customer_model.dart';
import '../../../common_models/employee_model.dart';
import '../../../common_models/product_model.dart';
import '../../../employees/data/repositories/employees_repository.dart';
import '../../../insights/presentation/widgets/cart_suggestions.dart';
import '../../../payment_methods/data/repositories/payment_methods_repository.dart';
import '../../../products/data/repositories/products_repository.dart';
import '../../data/repositories/sell_repository.dart';
import '../controllers/cart_controller.dart';
import '../states/cart_state.dart';
import '../widgets/checkout_line_tile.dart';
import '../widgets/checkout_summary_card.dart';
import '../widgets/customer_picker_sheet.dart';
import '../widgets/customer_selector_card.dart';
import '../widgets/discount_card.dart';
import '../widgets/held_sales_sheet.dart';
import '../widgets/line_edit_sheet.dart';
import '../widgets/payment_card.dart';
import '../widgets/served_by_selector.dart';

class CheckoutMobileView extends ConsumerStatefulWidget {
  /// Tablet: bill lines on the left, customer / payment on the right.
  final bool twoColumn;

  const CheckoutMobileView({super.key, this.twoColumn = false});

  @override
  ConsumerState<CheckoutMobileView> createState() => _CheckoutMobileViewState();
}

class _CheckoutMobileViewState extends ConsumerState<CheckoutMobileView> {
  late final TextEditingController _note = TextEditingController(text: ref.read(cartControllerProvider).note);
  bool _submitting = false;

  CartController get _cart => ref.read(cartControllerProvider.notifier);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _editLine(CartLine line) {
    CustomBottomSheet.show<void>(
      context,
      child: LineEditSheet(
        name: line.name,
        unit: line.unit,
        qty: line.qty,
        price: line.price,
        maxQty: line.maxQty,
        onSave: (qty, price) {
          _cart.setQty(line.key, qty);
          _cart.setPrice(line.key, price);
        },
      ),
    );
  }

  void _increment(CartLine line) {
    if (_cart.increment(line.key) == AddResult.limitReached) {
      HapticFeedback.heavyImpact();
      CustomSnackBar.error(
        context,
        '${AppStrings.onlyInStock} ${CurrencyFormatter.qty(line.maxQty ?? 0)} ${line.unit}',
      );
    }
  }

  /// Adds a "Customers also buy" product (one unit).
  void _addSuggested(ProductModel product) {
    final result = _cart.addProduct(product);
    if (result == AddResult.added) {
      HapticFeedback.selectionClick();
      return;
    }
    HapticFeedback.heavyImpact();
    CustomSnackBar.error(context, switch (result) {
      AddResult.limitReached =>
        '${AppStrings.onlyInStock} ${CurrencyFormatter.qty(product.sellableStock)} ${product.unit}',
      AddResult.expired => '${product.name}: ${AppStrings.onlyExpiredStock}',
      _ => '${product.name} ${AppStrings.isOutOfStock}',
    });
  }

  Future<void> _pickCustomer() async {
    final current = ref.read(cartControllerProvider).customer;
    final picked = await CustomBottomSheet.show<CustomerModel>(
      context,
      title: AppStrings.selectCustomer,
      child: CustomerPickerSheet(selectedId: current?.id),
    );
    if (picked != null) _cart.setCustomer(picked);
  }

  Future<void> _clearCart() async {
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.clearCartTitle,
      message: AppStrings.clearCartMessage,
      confirmLabel: AppStrings.clear,
    );
    if (ok) {
      _cart.clear();
      if (mounted) context.pop();
    }
  }

  Future<void> _complete() async {
    _cart.enforceServedBy();
    final cart = ref.read(cartControllerProvider);
    if (cart.isEmpty) return;
    if (!AccessGuard.canWrite(context, ref)) return;
    if (cart.overpaidByNonCash) {
      HapticFeedback.heavyImpact();
      CustomSnackBar.error(context, AppStrings.errOverpaidNonCash);
      return;
    }
    if (cart.due > 0 && cart.customer == null) {
      HapticFeedback.heavyImpact();
      CustomSnackBar.error(context, AppStrings.errDueNeedsCustomer);
      return;
    }
    // Prescription-only medicines: the pharmacist confirms the
    // prescription was checked before the sale goes through.
    final byId = {for (final p in ref.read(productsStreamProvider).value ?? const <ProductModel>[]) p.id: p};
    final rxNames = [
      for (final l in cart.lines)
        if (byId[l.productId]?.prescriptionRequired ?? false) l.name,
    ];
    if (rxNames.isNotEmpty) {
      final ok = await ConfirmDialog.show(
        context,
        title: AppStrings.rxInCartTitle,
        message: '${AppStrings.rxInCartMessage}\n\n${rxNames.map((n) => '•  $n').join('\n')}',
        confirmLabel: AppStrings.rxChecked,
        destructive: false,
      );
      if (!ok || !mounted) return;
    }
    setState(() => _submitting = true);
    try {
      final now = DateTime.now();
      final products = ref.read(productsStreamProvider).value ?? const [];
      final saved = await ref
          .read(sellRepositoryProvider)
          .completeSale(
            cart.toSaleDraft(invoiceNo: SellRepository.newInvoiceNo(now), at: now),
            products: {for (final p in products) p.id: p},
          );
      HapticFeedback.mediumImpact();
      _cart.clear();
      if (mounted) context.pushReplacement(RouteNames.saleSuccess, extra: saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  Future<void> _hold() async {
    if (await HeldSaleActions.holdCart(context, ref) && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartControllerProvider);
    final methods = ref.watch(activePaymentMethodsProvider);
    final isOwner = ref.watch(isOwnerProvider);
    // Only the owner chooses who served the sale; staff sales are always
    // credited to whoever is signed in.
    final employees = isOwner
        ? (ref.watch(employeesStreamProvider).value ?? const []).where((e) => e.active).toList()
        : const <EmployeeModel>[];
    // The owner can always discount; staff only when Shop settings allow.
    final canDiscount = cart.discountAllowed || isOwner;

    final lineWidgets = <Widget>[
      for (var i = 0; i < cart.lines.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.sm),
          child: FadeSlideIn(
            key: ValueKey(cart.lines[i].key),
            index: i,
            child: CheckoutLineTile(
              line: cart.lines[i],
              onIncrement: () => _increment(cart.lines[i]),
              onDecrement: () => _cart.decrement(cart.lines[i].key),
              onRemove: () => _cart.remove(cart.lines[i].key),
              onEdit: () => _editLine(cart.lines[i]),
            ),
          ),
        ),
      const SizedBox(height: AppSizes.sm),
      CartSuggestions(cartProductIds: [for (final l in cart.lines) l.productId], onAdd: _addSuggested),
    ];
    final detailWidgets = <Widget>[
      CustomerSelectorCard(customer: cart.customer, onTap: _pickCustomer, onClear: () => _cart.setCustomer(null)),
      const SizedBox(height: AppSizes.smd),
      if (employees.isNotEmpty) ...[
        ServedBySelector(employees: employees, selected: cart.employee, onChanged: _cart.setEmployee),
        const SizedBox(height: AppSizes.smd),
      ],
      if (canDiscount) ...[
        DiscountCard(value: cart.discountValue, type: cart.discountType, onChanged: _cart.setDiscount),
        const SizedBox(height: AppSizes.smd),
      ],
      PaymentCard(
        cart: cart,
        methods: methods,
        onSelectMethod: _cart.selectMethod,
        onPayLater: _cart.setPayLater,
        onAmountChanged: _cart.setTenderAmount,
        onTenderMethodChanged: _cart.setTenderMethod,
        onAddTender: _cart.addTender,
        onRemoveTender: _cart.removeTender,
      ),
      const SizedBox(height: AppSizes.smd),
      FormSection(
        title: AppStrings.note,
        icon: Icons.sticky_note_2_outlined,
        children: [
          PrimaryInputField(
            hint: AppStrings.saleNoteHint,
            controller: _note,
            maxLines: 2,
            onChanged: _cart.setNote,
            textCapitalization: TextCapitalization.sentences,
          ),
        ],
      ),
      const SizedBox(height: AppSizes.smd),
      CheckoutSummaryCard(cart: cart),
    ];

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.checkout,
            count: cart.lineCount,
            actions: [
              if (!cart.isEmpty) ...[
                CircleIconButton(icon: Icons.pause_circle_outline_rounded, onTap: _hold, tooltip: AppStrings.holdSale),
                CircleIconButton(icon: Icons.delete_sweep_outlined, onTap: _clearCart, tooltip: AppStrings.clear),
              ],
            ],
          ),
          Expanded(
            child: cart.isEmpty
                ? EmptyState(
                    icon: Icons.shopping_bag_outlined,
                    title: AppStrings.cartEmptyTitle,
                    message: AppStrings.cartEmptyHint,
                    actionLabel: AppStrings.addProducts,
                    onAction: () => context.pop(),
                  )
                : widget.twoColumn
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.smd, AppSizes.lg),
                          children: lineWidgets,
                        ),
                      ),
                      SizedBox(
                        width: 420,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(AppSizes.smd, AppSizes.xs, AppSizes.mdl, AppSizes.lg),
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          children: detailWidgets,
                        ),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.lg),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [...lineWidgets, ...detailWidgets],
                  ),
          ),
          if (!cart.isEmpty)
            Container(
              color: AppColors.background,
              padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.sm, AppSizes.mdl, AppSizes.md),
              child: PrimaryButton(
                label: '${AppStrings.completeSale} · ${CurrencyFormatter.format(cart.total)}',
                icon: Icons.check_circle_outline_rounded,
                loading: _submitting,
                onPressed: _complete,
              ),
            ),
        ],
      ),
    );
  }
}
