import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'invoices_mobile_view.dart';

class InvoicesTabView extends StatelessWidget {
  const InvoicesTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: InvoicesMobileView());
}
