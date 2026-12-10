import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'supplier_detail_mobile_view.dart';

class SupplierDetailTabView extends StatelessWidget {
  final String supplierId;

  const SupplierDetailTabView({super.key, required this.supplierId});

  @override
  Widget build(BuildContext context) => TabletFrame(child: SupplierDetailMobileView(supplierId: supplierId));
}
