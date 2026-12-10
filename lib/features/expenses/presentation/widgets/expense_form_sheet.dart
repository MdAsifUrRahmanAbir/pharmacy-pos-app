import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/catalog.dart';
import '../../../../core/constants/payment_method.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/form_section.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/primary_button.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../common_models/expense_model.dart';

/// Add / edit an expense in a bottom sheet.
class ExpenseFormSheet extends StatefulWidget {
  final ExpenseModel? initial;
  final Future<void> Function(ExpenseModel expense) onSubmit;

  const ExpenseFormSheet({super.key, this.initial, required this.onSubmit});

  @override
  State<ExpenseFormSheet> createState() => _ExpenseFormSheetState();
}

class _ExpenseFormSheetState extends State<ExpenseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _amount = TextEditingController(
    text: widget.initial == null ? '' : CurrencyFormatter.qty(widget.initial!.amount),
  );
  late final _note = TextEditingController(text: widget.initial?.note);
  late final _dateText = TextEditingController();
  late String _category = widget.initial?.category ?? Catalog.expenseCategories.first;
  late PaymentMethod _method = widget.initial?.paymentMethod ?? PaymentMethod.cash;
  late DateTime _date = widget.initial?.date ?? DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _dateText.text = DateFormatter.relativeDay(_date);
  }

  @override
  void dispose() {
    for (final c in [_title, _amount, _note, _dateText]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      // Keep the current time-of-day so ordering within a day is natural.
      final now = DateTime.now();
      _date = DateTime(picked.year, picked.month, picked.day, now.hour, now.minute);
      _dateText.text = DateFormatter.relativeDay(_date);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final expense = ExpenseModel(
      id: widget.initial?.id ?? '',
      title: _title.text.trim().isEmpty ? _category : _title.text.trim(),
      category: _category,
      amount: Validators.toDouble(_amount.text),
      note: _note.text,
      paymentMethod: _method,
      date: _date,
      createdAt: widget.initial?.createdAt ?? DateTime.now(),
    );
    try {
      await widget.onSubmit(expense);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      CustomSnackBar.error(context, getErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PrimaryInputField(
            label: AppStrings.amount,
            hint: '0',
            controller: _amount,
            autofocus: widget.initial == null,
            prefixText: '${CurrencyFormatter.symbol} ',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: PrimaryInputField.decimalFormatters,
            validator: Validators.positiveNumber,
          ),
          const SizedBox(height: AppSizes.md),
          Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.sm,
            children: [
              for (final c in Catalog.expenseCategories)
                PillChip(
                  label: c,
                  compact: true,
                  icon: Catalog.iconForExpense(c),
                  selected: c == _category,
                  onTap: () => setState(() => _category = c),
                ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.titleOptional,
            hint: AppStrings.expenseTitleHint,
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: AppSizes.md),
          Row(
            children: [
              Expanded(
                child: PrimaryInputField(
                  label: AppStrings.date,
                  controller: _dateText,
                  readOnly: true,
                  onTap: _pickDate,
                  suffixIcon: const Icon(Icons.calendar_month_outlined),
                ),
              ),
              const SizedBox(width: AppSizes.smd),
              Expanded(
                child: DropdownField<PaymentMethod>(
                  label: AppStrings.paidWith,
                  value: _method,
                  items: PaymentMethod.values.where((m) => m != PaymentMethod.credit).toList(),
                  itemLabel: (m) => m.label,
                  onChanged: (m) => setState(() => _method = m ?? _method),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          PrimaryInputField(
            label: AppStrings.noteOptional,
            controller: _note,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: AppSizes.lg),
          PrimaryButton(
            label: widget.initial == null ? AppStrings.addExpense : AppStrings.saveChanges,
            icon: Icons.check_rounded,
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
