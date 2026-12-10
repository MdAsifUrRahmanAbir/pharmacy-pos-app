import 'package:flutter/material.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/widgets/utility/tablet_frame.dart';
import 'invoice_detail_mobile_view.dart';

class InvoiceDetailTabView extends StatelessWidget {
  final String saleId;

  const InvoiceDetailTabView({super.key, required this.saleId});

  @override
  Widget build(BuildContext context) {
    return TabletFrame(
      maxWidth: AppSizes.receiptMaxWidth + AppSizes.xxl * 2,
      child: InvoiceDetailMobileView(saleId: saleId),
    );
  }
}
