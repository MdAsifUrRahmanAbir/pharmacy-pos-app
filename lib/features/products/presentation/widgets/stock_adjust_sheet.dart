import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/common/status_pill.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/stock_batch.dart';
import '../../../common_models/stock_loss_model.dart';
import '../../../common_models/supplier_transaction_model.dart';
import '../../../suppliers/presentation/widgets/supplier_purchase_fields.dart';

/// Restock (as a new lot with its own expiry date) or remove stock
/// without opening the full form. Shows the lots on hand and can write off
/// expired ones. Removing asks why: a loss reason is recorded under
/// Damage & waste, `null` (count correction) only fixes the number.
/// Adding can optionally record who supplied it and what was paid.
class StockAdjustSheet extends StatefulWidget {
  final ProductModel product;
  final Future<void> Function(double qty, DateTime? expiry, SupplierPurchase? purchase) onAdd;
  final Future<void> Function(double qty, StockLossReason? reason) onRemove;
  final Future<void> Function() onWriteOffExpired;

  const StockAdjustSheet({
    super.key,
    required this.product,
    required this.onAdd,
    required this.onRemove,
    required this.onWriteOffExpired,
  });

  @override
  State<StockAdjustSheet> createState() => _StockAdjustSheetState();
}

class _StockAdjustSheetState extends State<StockAdjustSheet> {
  final _formKey = GlobalKey<FormState>();
  final _supplier = SupplierPurchaseController();
  final _amount = TextEditingController();
  final _expiryText = TextEditingController();
  bool _adding = true;
  bool _saving = false;
  StockLossReason? _reason = StockLossReason.damaged;
  DateTime? _expiry;

  double get _qty => Validators.toDouble(_amount.text);
  double get _delta => _qty * (_adding ? 1 : -1);

  @override
  void dispose() {
    _amount.dispose();
    _expiryText.dispose();
    _supplier.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _saving = true);
    try {
      await action();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  /// Quantity × cost price — the default bill when a supplier is chosen.
  double get _suggestedBill => _qty * widget.product.cost;

  Future<void> _save() {
    if (_qty <= 0) return Future.value();
    if (_adding && !(_formKey.currentState?.validate() ?? true)) return Future.value();
    final purchase = _supplier.result(suggestedTotal: _suggestedBill);
    return _run(() => _adding ? widget.onAdd(_qty, _expiry, purchase) : widget.onRemove(_qty, _reason));
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? DateTime(now.year, now.month + 6, now.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 20),
      helpText: AppStrings.expiryDateOptional,
    );
    if (picked != null) _setExpiry(picked);
  }

  void _setExpiry(DateTime? date) {
    setState(() {
      _expiry = date;
      _expiryText.text = date == null ? '' : DateFormatter.shortDate(date);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final lots = p.stockBatches;
    final after = p.stock + _delta;

    Widget modeButton(bool adding, String label, IconData icon) {
      final selected = _adding == adding;
      final color = adding ? AppColors.success : AppColors.error;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _adding = adding),
          child: AnimatedContainer(
            duration: AppDurations.fast,
            height: AppSizes.circleButton,
            decoration: BoxDecoration(
              color: selected ? color.withValues(alpha: 0.12) : AppColors.background,
              borderRadius: BorderRadius.circular(AppSizes.radiusFull),
              border: Border.all(color: selected ? color : AppColors.background, width: AppSizes.borderThick),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: selected ? color : AppColors.textSecondary, size: AppSizes.iconSm),
                const SizedBox(width: AppSizes.xs),
                Text(label, style: AppTextStyles.label.copyWith(color: selected ? color : AppColors.textSecondary)),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(p.name, style: AppTextStyles.titleBold),
        Text('${AppStrings.currentStock}: ${CurrencyFormatter.qty(p.stock)} ${p.unit}', style: AppTextStyles.caption),
        if (lots.length > 1 || p.hasDatedStock) ...[
          const SizedBox(height: AppSizes.smd),
          _LotList(lots: lots, unit: p.unit),
        ],
        if (p.hasExpiredStock) ...[
          const SizedBox(height: AppSizes.sm),
          OutlinedButton.icon(
            onPressed: _saving ? null : () => _run(widget.onWriteOffExpired),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.delete_sweep_outlined),
            label: Text('${AppStrings.writeOffExpired} (${CurrencyFormatter.qty(p.expiredQty)} ${p.unit})'),
          ),
        ],
        const SizedBox(height: AppSizes.md),
        Row(
          children: [
            modeButton(true, AppStrings.addStock, Icons.add_rounded),
            const SizedBox(width: AppSizes.sm),
            modeButton(false, AppStrings.removeStock, Icons.remove_rounded),
          ],
        ),
        const SizedBox(height: AppSizes.md),
        PrimaryInputField(
          label: '${AppStrings.quantity} (${p.unit})',
          hint: '0',
          controller: _amount,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: PrimaryInputField.decimalFormatters,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSizes.sm),
        Wrap(
          spacing: AppSizes.sm,
          children: [
            for (final q in [1, 5, 10, 25, 50])
              ActionChip(
                label: Text('$q'),
                backgroundColor: AppColors.background,
                side: BorderSide.none,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
                onPressed: () => setState(() => _amount.text = CurrencyFormatter.qty(_qty + q)),
              ),
          ],
        ),
        AnimatedSize(
          duration: AppDurations.medium,
          curve: Curves.easeOut,
          child: !_adding
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSizes.smd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: AppSizes.sm,
                        runSpacing: AppSizes.sm,
                        children: [
                          for (final r in StockLossReason.values)
                            PillChip(
                              label: r.label,
                              icon: r.icon,
                              compact: true,
                              selected: _reason == r,
                              onTap: () => setState(() => _reason = r),
                            ),
                          PillChip(
                            label: AppStrings.countCorrection,
                            icon: Icons.tune_rounded,
                            compact: true,
                            selected: _reason == null,
                            onTap: () => setState(() => _reason = null),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.xs),
                      const Text(AppStrings.removeReasonHint, style: AppTextStyles.caption),
                    ],
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.only(top: AppSizes.sm),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PrimaryInputField(
                          label: AppStrings.expiryDateOptional,
                          hint: AppStrings.newLotExpiryHint,
                          controller: _expiryText,
                          readOnly: true,
                          onTap: _pickExpiry,
                          suffixIcon: _expiry == null
                              ? const Icon(Icons.event_outlined)
                              : IconButton(
                                  tooltip: AppStrings.clear,
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () => _setExpiry(null),
                                ),
                        ),
                        const SizedBox(height: AppSizes.md),
                        SupplierPurchaseFields(controller: _supplier, suggestedTotal: _suggestedBill),
                      ],
                    ),
                  ),
                ),
        ),
        const SizedBox(height: AppSizes.sm),
        Text(
          _adding
              ? '${AppStrings.stockAfter}: ${CurrencyFormatter.qty(after)} ${p.unit}'
              : '${AppStrings.stockAfter}: ${CurrencyFormatter.qty(after)} ${p.unit} · ${AppStrings.removesSoonestFirst}',
          style: AppTextStyles.label.copyWith(color: after < 0 ? AppColors.error : AppColors.textSecondary),
        ),
        const SizedBox(height: AppSizes.lg),
        PrimaryButton(
          label: AppStrings.updateStock,
          icon: Icons.inventory_rounded,
          loading: _saving,
          onPressed: _qty <= 0 ? null : _save,
        ),
      ],
    );
  }
}

/// Lots on hand, soonest expiry first.
class _LotList extends StatelessWidget {
  final List<StockBatch> lots;
  final String unit;

  const _LotList({required this.lots, required this.unit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.sm),
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(AppSizes.radiusLg)),
      child: Column(
        children: [
          for (final b in lots)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSizes.xs),
              child: Row(
                children: [
                  Icon(
                    b.expiryDate == null ? Icons.inventory_2_outlined : Icons.event_outlined,
                    size: AppSizes.iconSm,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Expanded(
                    child: Text(
                      b.expiryDate == null
                          ? AppStrings.noExpiry
                          : '${AppStrings.expires} ${DateFormatter.shortDate(b.expiryDate!)}',
                      style: AppTextStyles.body,
                    ),
                  ),
                  if (b.isExpired)
                    const Padding(
                      padding: EdgeInsets.only(right: AppSizes.sm),
                      child: StatusPill(label: AppStrings.expired, tone: StatusTone.error),
                    )
                  else if ((b.daysToExpiry ?? 999) <= ProductModel.expirySoonDays)
                    const Padding(
                      padding: EdgeInsets.only(right: AppSizes.sm),
                      child: StatusPill(label: AppStrings.expiringSoon, tone: StatusTone.warning),
                    ),
                  Text('${CurrencyFormatter.qty(b.qty)} $unit', style: AppTextStyles.label),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
