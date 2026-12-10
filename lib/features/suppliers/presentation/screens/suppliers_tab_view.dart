import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'suppliers_mobile_view.dart';

class SuppliersTabView extends StatelessWidget {
  const SuppliersTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: SuppliersMobileView());
}
