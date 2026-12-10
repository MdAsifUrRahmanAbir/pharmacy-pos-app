import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common/form_section.dart';
import '../../../../core/widgets/common/primary_input_field.dart';
import '../states/cart_state.dart';

/// Discount as a flat amount or a percentage of the subtotal.
class DiscountCard extends StatefulWidget {
  final double value;
  final DiscountType type;
  final void Function(double value, DiscountType type) onChanged;

  const DiscountCard({super.key, required this.value, required this.type, required this.onChanged});

  @override
  State<DiscountCard> createState() => _DiscountCardState();
}

class _DiscountCardState extends State<DiscountCard> {
  late final _controller =
      TextEditingController(text: widget.value == 0 ? '' : CurrencyFormatter.qty(widget.value));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormSection(
      title: AppStrings.discount,
      icon: Icons.local_offer_outlined,
      children: [
        Row(
          children: [
            Expanded(
              child: PrimaryInputField(
                hint: '0',
                controller: _controller,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: PrimaryInputField.decimalFormatters,
                textInputAction: TextInputAction.done,
                onChanged: (t) => widget.onChanged(Validators.toDouble(t), widget.type),
              ),
            ),
            const SizedBox(width: AppSizes.smd),
            _TypeToggle(
              type: widget.type,
              onChanged: (t) => widget.onChanged(Validators.toDouble(_controller.text), t),
            ),
          ],
        ),
      ],
    );
  }
}

class _TypeToggle extends StatelessWidget {
  final DiscountType type;
  final ValueChanged<DiscountType> onChanged;

  const _TypeToggle({required this.type, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget option(DiscountType t, String label) {
      final selected = type == t;
      return GestureDetector(
        onTap: () => onChanged(t),
        child: AnimatedContainer(
          duration: AppDurations.fast,
          width: AppSizes.circleButton + AppSizes.xs,
          height: AppSizes.circleButton - AppSizes.xs,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.transparent,
            borderRadius: BorderRadius.circular(AppSizes.radiusFull),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.textOnPrimary : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: AppSizes.fontMd,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSizes.xs),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSizes.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          option(DiscountType.flat, CurrencyFormatter.symbol),
          option(DiscountType.percent, '%'),
        ],
      ),
    );
  }
}
