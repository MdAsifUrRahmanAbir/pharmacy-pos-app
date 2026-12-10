import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'stock_losses_mobile_view.dart';
import 'stock_losses_tab_view.dart';

class StockLossesScreen extends StatelessWidget {
  const StockLossesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(mobile: StockLossesMobileView(), tablet: StockLossesTabView()),
    );
  }
}
