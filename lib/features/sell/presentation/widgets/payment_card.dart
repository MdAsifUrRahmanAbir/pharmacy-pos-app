import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/payment_method.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/form_section.dart';
import '../../../../core/widgets/common/pill_chip.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../../../common_models/payment_method_model.dart';
import '../states/cart_state.dart';

/// How the customer pays: the shop's payment methods (plus "Due") as
/// chips, the amount received with quick-cash shortcuts, and — for a split
/// payment — one row per method. Shows the change / due live.
class PaymentCard extends StatefulWidget {
  final CartState cart;

  /// The shop's active methods (never empty).
  final List<PaymentMethodModel> methods;
  final ValueChanged<PaymentMethodModel> onSelectMethod;
  final VoidCallback onPayLater;
  final void Function(int key, double? amount) onAmountChanged;
  final void Function(int key, PaymentMethodModel method) onTenderMethodChanged;
  final VoidCallback onAddTender;
  final ValueChanged<int> onRemoveTender;

  const PaymentCard({
    super.key,
    required this.cart,
    required this.methods,
    required this.onSelectMethod,
    required this.onPayLater,
    required this.onAmountChanged,
    required this.onTenderMethodChanged,
    required this.onAddTender,
    required this.onRemoveTender,
  });

  @override
  State<PaymentCard> createState() => _PaymentCardState();
}

class _PaymentCardState extends State<PaymentCard> {
  /// One text field per payment row, by [CartTender.key].
  final Map<int, TextEditingController> _fields = {};

  CartState get _cart => widget.cart;

  @override
  void didUpdateWidget(covariant PaymentCard old) {
    super.didUpdateWidget(old);
    final keys = {for (final t in _cart.tenders) t.key};
    _fields.removeWhere((key, c) {
      if (keys.contains(key)) return false;
      c.dispose();
      return true;
    });
    // The bill changed (amounts reset to automatic) → clear typed text.
    for (final t in _cart.tenders) {
      final c = _fields[t.key];
      if (t.amount == null && c != null && c.text.isNotEmpty) c.clear();
    }
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _field(CartTender t) => _fields.putIfAbsent(
    t.key,
    () => TextEditingController(text: t.amount == null ? '' : CurrencyFormatter.qty(t.amount!)),
  );

  void _onTyped(CartTender t, String text) =>
      widget.onAmountChanged(t.key, text.trim().isEmpty ? null : Validators.toDouble(text));

  void _setAmount(CartTender t, double v) {
    _field(t).text = CurrencyFormatter.qty(v);
    widget.onAmountChanged(t.key, v);
  }

  /// Exact, then the next round notes above the total.
  List<double> _quickAmounts() {
    final t = _cart.total;
    final out = <double>{t};
    for (final step in [50.0, 100.0, 500.0, 1000.0]) {
      final v = (t / step).ceil() * step;
      if (v > t) out.add(v);
    }
    return out.take(4).toList();
  }

  PaymentMethodModel _byId(String id) =>
      widget.methods.firstWhere((m) => m.id == id, orElse: () => widget.methods.first);

  @override
  Widget build(BuildContext context) {
    final cart = _cart;
    final single = cart.tenders.isEmpty ? null : cart.tenders.first;
    return FormSection(
      title: AppStrings.payment,
      icon: Icons.account_balance_wallet_outlined,
      children: [
        if (!cart.isSplit) ...[
          Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.sm,
            children: [
              for (final m in widget.methods)
                PillChip(
                  label: m.name,
                  icon: m.type.icon,
                  compact: true,
                  selected: !cart.payLater && single?.method.id == m.id,
                  onTap: () => widget.onSelectMethod(m),
                ),
              PillChip(
                label: AppStrings.payLater,
                icon: PaymentMethod.credit.icon,
                compact: true,
                selected: cart.payLater,
                onTap: widget.onPayLater,
              ),
            ],
          ),
          if (single != null) ...(cart.payLater ? _advance(single) : _singleAmount(single)),
        ] else
          for (var i = 0; i < cart.tenders.length; i++) _splitRow(i),
        if (widget.methods.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.onAddTender,
              icon: Icon(cart.isSplit ? Icons.add_rounded : Icons.call_split_rounded, size: AppSizes.iconSm),
              label: Text(cart.isSplit ? AppStrings.addMethod : AppStrings.splitPayment),
            ),
          ),
        AnimatedSwitcher(duration: AppDurations.medium, child: _readout(cart)),
      ],
    );
  }

  /// One method pays: amount received (blank = exact) and quick cash.
  List<Widget> _singleAmount(CartTender t) => [
    PrimaryInputField(
      label: AppStrings.amountReceived,
      hint: CurrencyFormatter.qty(_cart.total),
      controller: _field(t),
      prefixText: '${CurrencyFormatter.symbol} ',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: PrimaryInputField.decimalFormatters,
      textInputAction: TextInputAction.done,
      onChanged: (text) => _onTyped(t, text),
    ),
    if (t.method.details.isNotEmpty) _Details(method: t.method),
    if (t.method.isCash && _cart.total > 0)
      Wrap(
        spacing: AppSizes.sm,
        runSpacing: AppSizes.sm,
        children: [
          for (final a in _quickAmounts())
            ActionChip(
              label: Text(CurrencyFormatter.format(a)),
              onPressed: () => _setAmount(t, a),
              backgroundColor: AppColors.background,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusFull)),
            ),
        ],
      ),
  ];

  /// "Due": an optional advance and what it was paid with.
  List<Widget> _advance(CartTender t) => [
    Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: PrimaryInputField(
            label: AppStrings.advancePaid,
            hint: '0',
            controller: _field(t),
            prefixText: '${CurrencyFormatter.symbol} ',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: PrimaryInputField.decimalFormatters,
            textInputAction: TextInputAction.done,
            onChanged: (text) => _onTyped(t, text),
          ),
        ),
        if (widget.methods.length > 1) ...[
          const SizedBox(width: AppSizes.smd),
          Expanded(
            child: DropdownField<String>(
              label: AppStrings.paidWithLabel,
              value: t.method.id,
              items: [for (final m in widget.methods) m.id],
              itemLabel: (id) => _byId(id).name,
              onChanged: (id) {
                if (id != null) widget.onTenderMethodChanged(t.key, _byId(id));
              },
            ),
          ),
        ],
      ],
    ),
  ];

  /// Split payment row: method, amount (the last row's blank = the rest),
  /// remove.
  Widget _splitRow(int i) {
    final t = _cart.tenders[i];
    final isLast = i == _cart.tenders.length - 1;
    return Row(
      key: ValueKey('tender-${t.key}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: DropdownButtonFormField<String>(
            key: ValueKey('tender-method-${t.key}-${t.method.id}'),
            initialValue: t.method.id,
            isExpanded: true,
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            dropdownColor: AppColors.surface,
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            style: AppTextStyles.body,
            items: [
              for (final m in widget.methods)
                DropdownMenuItem(
                  value: m.id,
                  child: Row(
                    children: [
                      Icon(m.type.icon, size: AppSizes.iconSm, color: AppColors.textSecondary),
                      const SizedBox(width: AppSizes.xs),
                      Flexible(child: Text(m.name, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
            ],
            onChanged: (id) {
              if (id != null) widget.onTenderMethodChanged(t.key, _byId(id));
            },
          ),
        ),
        const SizedBox(width: AppSizes.sm),
        Expanded(
          flex: 4,
          child: PrimaryInputField(
            hint: isLast ? CurrencyFormatter.qty(_cart.tenderAmount(i)) : '0',
            controller: _field(t),
            prefixText: '${CurrencyFormatter.symbol} ',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: PrimaryInputField.decimalFormatters,
            textInputAction: isLast ? TextInputAction.done : TextInputAction.next,
            onChanged: (text) => _onTyped(t, text),
          ),
        ),
        IconButton(
          tooltip: AppStrings.remove,
          onPressed: () => widget.onRemoveTender(t.key),
          icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _readout(CartState cart) {
    if (cart.overpaidByNonCash) {
      return const _Message(key: ValueKey('nonCash'), text: AppStrings.errOverpaidNonCash);
    }
    if (cart.change > 0) {
      return _Readout(
        key: const ValueKey('change'),
        label: AppStrings.changeToReturn,
        value: cart.change,
        color: AppColors.success,
        background: AppColors.successSoft,
      );
    }
    if (cart.due > 0) {
      return _Readout(
        key: const ValueKey('due'),
        label: cart.isSplit ? AppStrings.remaining : AppStrings.dueAmount,
        value: cart.due,
        color: AppColors.warning,
        background: AppColors.warningSoft,
      );
    }
    return const SizedBox.shrink(key: ValueKey('none'));
  }
}

/// "bKash: 01711-000000" under the amount, so the cashier can read it out.
class _Details extends StatelessWidget {
  final PaymentMethodModel method;

  const _Details({required this.method});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(method.type.icon, size: AppSizes.iconXs, color: AppColors.textSecondary),
        const SizedBox(width: AppSizes.xs),
        Expanded(child: SelectableText('${method.name}: ${method.details}', style: AppTextStyles.caption)),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final String text;

  const _Message({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.smd),
      decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: BorderRadius.circular(AppSizes.radiusLg)),
      child: Text(text, style: AppTextStyles.label.copyWith(color: AppColors.error)),
    );
  }
}

class _Readout extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final Color background;

  const _Readout({super.key, required this.label, required this.value, required this.color, required this.background});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: AppSizes.smd),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppSizes.radiusLg)),
      child: Row(
        children: [
          Text(label, style: AppTextStyles.label.copyWith(color: color)),
          const Spacer(),
          Text(CurrencyFormatter.format(value), style: AppTextStyles.titleBold.copyWith(color: color)),
        ],
      ),
    );
  }
}
