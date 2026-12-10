import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'supplier_detail_mobile_view.dart';
import 'supplier_detail_tab_view.dart';

class SupplierDetailScreen extends StatelessWidget {
  final String supplierId;

  const SupplierDetailScreen({super.key, required this.supplierId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Responsive(
        mobile: SupplierDetailMobileView(supplierId: supplierId),
        tablet: SupplierDetailTabView(supplierId: supplierId),
      ),
    );
  }
}
