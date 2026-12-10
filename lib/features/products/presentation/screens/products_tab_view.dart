import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/utility/tablet_frame.dart';
import 'products_mobile_view.dart';

class ProductsTabView extends StatelessWidget {
  const ProductsTabView({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabletFrame(maxWidth: AppSizes.contentMaxWidth * 1.4, child: ProductsMobileView());
  }
}
