import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import '../../../common_models/product_model.dart';
import 'product_form_mobile_view.dart';
import 'product_form_tab_view.dart';

class ProductFormScreen extends StatelessWidget {
  final ProductModel? product;

  const ProductFormScreen({super.key, this.product});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Responsive(
        mobile: ProductFormMobileView(product: product),
        tablet: ProductFormTabView(product: product),
      ),
    );
  }
}
