import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../widgets/bill_panel.dart';
import 'sell_mobile_view.dart';

/// Tablet counter: medicine grid on the left, the live bill on the right.
class SellTabView extends StatelessWidget {
  const SellTabView({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.background,
      child: Row(
        children: [
          Expanded(child: SellMobileView(showCartBar: false)),
          BillPanel(),
        ],
      ),
    );
  }
}
