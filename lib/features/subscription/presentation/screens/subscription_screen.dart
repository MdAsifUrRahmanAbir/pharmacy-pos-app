import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'subscription_mobile_view.dart';
import 'subscription_tab_view.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: SubscriptionMobileView(),
        tablet: SubscriptionTabView(),
      ),
    );
  }
}
