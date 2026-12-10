import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'customers_mobile_view.dart';

class CustomersTabView extends StatelessWidget {
  const CustomersTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: CustomersMobileView());
}
