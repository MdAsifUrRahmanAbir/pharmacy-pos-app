import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'customer_detail_mobile_view.dart';
import 'customer_detail_tab_view.dart';

class CustomerDetailScreen extends StatelessWidget {
  final String customerId;

  const CustomerDetailScreen({super.key, required this.customerId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Responsive(
        mobile: CustomerDetailMobileView(customerId: customerId),
        tablet: CustomerDetailTabView(customerId: customerId),
      ),
    );
  }
}
