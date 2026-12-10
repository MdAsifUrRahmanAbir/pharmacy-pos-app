import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import '../../../common_models/sale_model.dart';
import 'sale_success_mobile_view.dart';
import 'sale_success_tab_view.dart';

class SaleSuccessScreen extends StatelessWidget {
  final SaleModel sale;

  const SaleSuccessScreen({super.key, required this.sale});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Responsive(
        mobile: SaleSuccessMobileView(sale: sale),
        tablet: SaleSuccessTabView(sale: sale),
      ),
    );
  }
}
