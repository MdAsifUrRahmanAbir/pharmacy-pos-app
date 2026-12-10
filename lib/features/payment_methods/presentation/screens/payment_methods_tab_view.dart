import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'payment_methods_mobile_view.dart';

class PaymentMethodsTabView extends StatelessWidget {
  const PaymentMethodsTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: PaymentMethodsMobileView());
}
