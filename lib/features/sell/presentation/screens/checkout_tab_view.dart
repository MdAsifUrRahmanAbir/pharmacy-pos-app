import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/utility/tablet_frame.dart';
import 'checkout_mobile_view.dart';

/// Tablet checkout: bill lines and payment side by side.
class CheckoutTabView extends StatelessWidget {
  const CheckoutTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(
        maxWidth: AppSizes.contentMaxWidth * 1.8,
        child: CheckoutMobileView(twoColumn: true),
      );
}
