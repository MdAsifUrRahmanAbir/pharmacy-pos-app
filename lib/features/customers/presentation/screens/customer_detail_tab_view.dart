import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'customer_detail_mobile_view.dart';

class CustomerDetailTabView extends StatelessWidget {
  final String customerId;

  const CustomerDetailTabView({super.key, required this.customerId});

  @override
  Widget build(BuildContext context) => TabletFrame(child: CustomerDetailMobileView(customerId: customerId));
}
