import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'products_mobile_view.dart';
import 'products_tab_view.dart';

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: ProductsMobileView(),
        tablet: ProductsTabView(),
      ),
    );
  }
}
