import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/stock_loss_model.dart';
import 'product_picker_sheet.dart';

/// Records damaged / expired / wasted / lost stock: product, quantity,
/// reason, note — with the loss value at purchase price. Pops `true` when
/// saved.
class StockLossFormSheet extends StatefulWidget {
  /// Pre-selected product (from the Products tab); null = pick one.
  final ProductModel? product;

  final Future<void> Function(ProductModel product, double qty, StockLossReason reason, String note) onSubmit;

  const StockLossFormSheet({super.key, this.product, required this.onSubmit});

  @override
  State<StockLossFormSheet> createState() => _StockLossFormSheetState();
}

class _StockLossFormSheetState extends State<StockLossFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _qty = TextEditingController();
  final _note = TextEditingController();
  late final _productText = TextEditingController(text: widget.product?.name ?? '');
  late ProductModel? _product = widget.product;
  StockLossReason _reason = StockLossReason.damaged;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_qty, _note, _productText]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickProduct() async {
    final picked = await CustomBottomSheet.show<ProductModel>(
      context,
      title: AppStrings.selectProduct,
      child: const ProductPickerSheet(),
    );
    if (picked == null) return;
    setState(() {
      _product = picked;
      _productText.text = picked.name;
    });
    if (_reason == StockLossReason.expired) _fillExpired();
  }

  void _setReason(StockLossReason r) {
    setState(() => _reason = r);
    if (r == StockLossReason.expired) _fillExpired();
  }

  /// "Expired" with expired lots on hand → suggest exactly those.
  void _fillExpired() {
    final p = _product;
    if (p != null && p.hasExpiredStock && _qty.text.trim().isEmpty) {
      setState(() => _qty.text = CurrencyFormatter.qty(p.expiredQty));
    }
  }

  String? _validateQty(String? v) {
    final base = Validators.positiveNumber(v);
    if (base != null) return base;
    final p = _product;
    if (p != null && Validators.toDouble(v ?? '') > p.stock + 0.0001) return AppStrings.errMoreThanStock;
    return null;
  }

  Future<void> _submit() async {
    if (_product == null) {
      CustomSnackBar.error(context, AppStrings.selectProduct);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSubmit(_product!, Validators.toDouble(_qty.text), _reason, _note.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _product;
    final value = p == null ? 0.0 : Validators.toDouble(_qty.text) * p.cost;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PrimaryInputField(
            label: AppStrings.product,
            hint: AppStrings.selectProduct,
            controller: _productText,
            readOnly: true,
            onTap: widget.product == null ? _pickProduct : null,
            suffixIcon: widget.product == null ? const Icon(Icons.keyboard_arrow_down_rounded) : null,
          ),
          if (p != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSizes.xs),
              child: Text(
                '${AppStrings.currentStock}: ${CurrencyFormatter.qty(p.stock)} ${p.unit}'
                '${p.hasExpiredStock ? ' · ${AppStrings.expired}: ${CurrencyFormatter.qty(p.expiredQty)}' : ''}',
                style: AppTextStyles.caption,
              ),
            ),
          const SizedBox(height: AppSizes.md),
          const Text(AppStrings.reason, style: AppTextStyles.label),
          const SizedBox(height: AppSizes.sm),
          Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.sm,
            children: [
              for (final r in StockLossReason.values)
                PillChip(
                  label: r.label,
                  icon: r.icon,
                  compact: true,
                  selected: r == _reason,
                  onTap: () => _setReason(r),
                ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: p == null ? AppStrings.quantity : '${AppStrings.quantity} (${p.unit})',
            hint: '0',
            controller: _qty,
            autofocus: widget.product != null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: PrimaryInputField.decimalFormatters,
            validator: _validateQty,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.noteOptional,
            controller: _note,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: AppSizes.md),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.smd),
            decoration: BoxDecoration(
              color: AppColors.errorSoft,
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.lossValue, style: AppTextStyles.label.copyWith(color: AppColors.error)),
                      const Text(AppStrings.lossAtCost, style: AppTextStyles.caption),
                    ],
                  ),
                ),
                Text(CurrencyFormatter.format(value), style: AppTextStyles.titleBold.copyWith(color: AppColors.error)),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          PrimaryButton(
            label: AppStrings.recordLoss,
            icon: Icons.inventory_rounded,
            color: AppColors.error,
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
