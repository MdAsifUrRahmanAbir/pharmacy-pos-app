import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import '../../../common_models/product_model.dart';
import 'product_form_mobile_view.dart';

class ProductFormTabView extends StatelessWidget {
  final ProductModel? product;

  const ProductFormTabView({super.key, this.product});

  @override
  Widget build(BuildContext context) => TabletFrame(child: ProductFormMobileView(product: product));
}
