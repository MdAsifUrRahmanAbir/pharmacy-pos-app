import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/utility/tablet_frame.dart';
import '../../../common_models/sale_model.dart';
import 'sale_success_mobile_view.dart';

class SaleSuccessTabView extends StatelessWidget {
  final SaleModel sale;

  const SaleSuccessTabView({super.key, required this.sale});

  @override
  Widget build(BuildContext context) {
    return TabletFrame(maxWidth: AppSizes.receiptMaxWidth, child: SaleSuccessMobileView(sale: sale));
  }
}
