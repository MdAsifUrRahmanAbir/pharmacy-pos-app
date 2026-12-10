import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../common_models/stock_batch.dart';

/// One editable lot row in the product form.
class LotDraft {
  final String id;
  final TextEditingController qty;
  DateTime? expiry;
  final DateTime receivedAt;

  LotDraft({required this.id, String qty = '', this.expiry, DateTime? receivedAt})
      : qty = TextEditingController(text: qty),
        receivedAt = receivedAt ?? DateTime.now();

  factory LotDraft.fromBatch(StockBatch b) =>
      LotDraft(id: b.id, qty: CurrencyFormatter.qty(b.qty), expiry: b.expiryDate, receivedAt: b.receivedAt);

  factory LotDraft.empty() => LotDraft(id: StockBatch.newId());

  double get quantity => Validators.toDouble(qty.text);

  StockBatch toBatch() => StockBatch(id: id, qty: quantity, expiryDate: expiry, receivedAt: receivedAt);
}

/// Stock split into lots, each with its own optional expiry date — the
/// same product / barcode bought at different times (e.g. medicine) can
/// expire on different days. Sales use the soonest-expiring lot first.
class StockLotsEditor extends StatelessWidget {
  final List<LotDraft> lots;
  final String unit;
  final String qtyLabel;
  final VoidCallback onChanged;
  final VoidCallback onAdd;
  final ValueChanged<LotDraft> onRemove;

  const StockLotsEditor({
    super.key,
    required this.lots,
    required this.unit,
    required this.qtyLabel,
    required this.onChanged,
    required this.onAdd,
    required this.onRemove,
  });

  Future<void> _pickExpiry(BuildContext context, LotDraft lot) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: lot.expiry ?? DateTime(now.year, now.month + 6, now.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 20),
      helpText: AppStrings.expiryDateOptional,
    );
    if (picked == null) return;
    lot.expiry = picked;
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final total = lots.fold<double>(0, (s, l) => s + l.quantity);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Text(AppStrings.stockLots, style: AppTextStyles.label)),
            Text(
              '${AppStrings.total}: ${CurrencyFormatter.qty(total)} $unit',
              style: AppTextStyles.label.copyWith(color: AppColors.primary),
            ),
          ],
        ),
        const Text(AppStrings.stockLotsHint, style: AppTextStyles.caption),
        const SizedBox(height: AppSizes.sm),
        for (var i = 0; i < lots.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSizes.sm),
            child: _LotRow(
              key: ObjectKey(lots[i]),
              lot: lots[i],
              label: lots.length == 1 ? qtyLabel : '${AppStrings.lot} ${i + 1}',
              canRemove: lots.length > 1,
              onChanged: onChanged,
              onPickExpiry: () => _pickExpiry(context, lots[i]),
              onClearExpiry: () {
                lots[i].expiry = null;
                onChanged();
              },
              onRemove: () => onRemove(lots[i]),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text(AppStrings.addLot),
          ),
        ),
      ],
    );
  }
}

class _LotRow extends StatelessWidget {
  final LotDraft lot;
  final String label;
  final bool canRemove;
  final VoidCallback onChanged;
  final VoidCallback onPickExpiry;
  final VoidCallback onClearExpiry;
  final VoidCallback onRemove;

  const _LotRow({
    super.key,
    required this.lot,
    required this.label,
    required this.canRemove,
    required this.onChanged,
    required this.onPickExpiry,
    required this.onClearExpiry,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final expired = lot.expiry != null &&
        DateFormatter.startOfDay(lot.expiry!).isBefore(DateFormatter.startOfDay(DateTime.now()));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          flex: 4,
          child: PrimaryInputField(
            label: label,
            hint: '0',
            controller: lot.qty,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: PrimaryInputField.decimalFormatters,
            validator: Validators.nonNegativeNumber,
            onChanged: (_) => onChanged(),
          ),
        ),
        const SizedBox(width: AppSizes.sm),
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(AppStrings.expiry, style: AppTextStyles.label),
              const SizedBox(height: AppSizes.sm),
              GestureDetector(
                onTap: onPickExpiry,
                child: InputDecorator(
                  decoration: InputDecoration(
                    suffixIcon: lot.expiry == null
                        ? const Icon(Icons.event_outlined, size: AppSizes.iconSm)
                        : IconButton(
                            tooltip: AppStrings.clear,
                            icon: const Icon(Icons.close_rounded, size: AppSizes.iconSm),
                            onPressed: onClearExpiry,
                          ),
                  ),
                  child: Text(
                    lot.expiry == null ? AppStrings.noExpiry : DateFormatter.shortDate(lot.expiry!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(
                      color: lot.expiry == null ? AppColors.textHint : (expired ? AppColors.error : null),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (canRemove)
          IconButton(
            tooltip: AppStrings.delete,
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
            onPressed: onRemove,
          ),
      ],
    );
  }
}
