import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'stock_losses_mobile_view.dart';

class StockLossesTabView extends StatelessWidget {
  const StockLossesTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: StockLossesMobileView());
}
