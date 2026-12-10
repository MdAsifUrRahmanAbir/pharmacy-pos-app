import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';

/// Adds an item that isn't in the catalog — handy for tea stalls, food
/// carts and services with changing prices.
class CustomItemSheet extends StatefulWidget {
  final void Function(String name, double price, double qty) onAdd;

  const CustomItemSheet({super.key, required this.onAdd});

  @override
  State<CustomItemSheet> createState() => _CustomItemSheetState();
}

class _CustomItemSheetState extends State<CustomItemSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _qty = TextEditingController(text: '1');

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _qty.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final name = _name.text.trim().isEmpty ? AppStrings.customItem : _name.text.trim();
    widget.onAdd(name, Validators.toDouble(_price.text), Validators.toDouble(_qty.text, fallback: 1));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryInputField(
            label: AppStrings.itemName,
            hint: AppStrings.customItemHint,
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            autofocus: true,
          ),
          const SizedBox(height: AppSizes.md),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: PrimaryInputField(
                  label: AppStrings.price,
                  hint: '0',
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: PrimaryInputField.decimalFormatters,
                  validator: Validators.positiveNumber,
                ),
              ),
              const SizedBox(width: AppSizes.smd),
              Expanded(
                flex: 2,
                child: PrimaryInputField(
                  label: AppStrings.qty,
                  controller: _qty,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: PrimaryInputField.decimalFormatters,
                  validator: Validators.positiveNumber,
                  textInputAction: TextInputAction.done,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.lg),
          PrimaryButton(label: AppStrings.addToSale, icon: Icons.add_shopping_cart_rounded, onPressed: _submit),
        ],
      ),
    );
  }
}
