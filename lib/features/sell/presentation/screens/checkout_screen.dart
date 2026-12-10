import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'checkout_mobile_view.dart';
import 'checkout_tab_view.dart';

class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: CheckoutMobileView(),
        tablet: CheckoutTabView(),
      ),
    );
  }
}
