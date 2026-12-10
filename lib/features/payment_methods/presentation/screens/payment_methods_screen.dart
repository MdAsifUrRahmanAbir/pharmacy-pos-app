import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'payment_methods_mobile_view.dart';
import 'payment_methods_tab_view.dart';

class PaymentMethodsScreen extends StatelessWidget {
  const PaymentMethodsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(mobile: PaymentMethodsMobileView(), tablet: PaymentMethodsTabView()),
    );
  }
}
