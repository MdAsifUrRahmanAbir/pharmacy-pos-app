import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'suppliers_mobile_view.dart';
import 'suppliers_tab_view.dart';

class SuppliersScreen extends StatelessWidget {
  const SuppliersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: SuppliersMobileView(),
        tablet: SuppliersTabView(),
      ),
    );
  }
}
