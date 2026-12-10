import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'subscription_mobile_view.dart';

class SubscriptionTabView extends StatelessWidget {
  const SubscriptionTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: SubscriptionMobileView());
}
