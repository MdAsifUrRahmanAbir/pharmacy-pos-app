import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';

/// Type an exact quantity (0.25 kg, 12 pcs) and optionally adjust the
/// price for this sale only.
class LineEditSheet extends StatefulWidget {
  final String name;
  final String unit;
  final double qty;
  final double price;
  final double? maxQty;
  final void Function(double qty, double price) onSave;

  const LineEditSheet({
    super.key,
    required this.name,
    required this.unit,
    required this.qty,
    required this.price,
    required this.onSave,
    this.maxQty,
  });

  @override
  State<LineEditSheet> createState() => _LineEditSheetState();
}

class _LineEditSheetState extends State<LineEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _qty = TextEditingController(text: CurrencyFormatter.qty(widget.qty));
  late final _price = TextEditingController(text: CurrencyFormatter.qty(widget.price));

  @override
  void dispose() {
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  String? _validateQty(String? v) {
    final base = Validators.positiveNumber(v);
    if (base != null) return base;
    final q = Validators.toDouble(v ?? '');
    if (widget.maxQty != null && q > widget.maxQty! + 0.0001) {
      return '${AppStrings.onlyInStock} ${CurrencyFormatter.qty(widget.maxQty!)} ${widget.unit}';
    }
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    widget.onSave(Validators.toDouble(_qty.text), Validators.toDouble(_price.text, fallback: widget.price));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.name, style: AppTextStyles.titleBold),
          const SizedBox(height: AppSizes.md),
          Row(
            children: [
              Expanded(
                child: PrimaryInputField(
                  label: '${AppStrings.qty} (${widget.unit})',
                  controller: _qty,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: PrimaryInputField.decimalFormatters,
                  validator: _validateQty,
                ),
              ),
              const SizedBox(width: AppSizes.smd),
              Expanded(
                child: PrimaryInputField(
                  label: AppStrings.unitPrice,
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: PrimaryInputField.decimalFormatters,
                  validator: Validators.positiveNumber,
                  textInputAction: TextInputAction.done,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.lg),
          PrimaryButton(label: AppStrings.update, icon: Icons.check_rounded, onPressed: _save),
        ],
      ),
    );
  }
}
