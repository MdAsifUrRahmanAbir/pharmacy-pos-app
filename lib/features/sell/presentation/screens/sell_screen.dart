import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'sell_mobile_view.dart';
import 'sell_tab_view.dart';

class SellScreen extends StatelessWidget {
  const SellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: SellMobileView(),
        tablet: SellTabView(),
      ),
    );
  }
}
