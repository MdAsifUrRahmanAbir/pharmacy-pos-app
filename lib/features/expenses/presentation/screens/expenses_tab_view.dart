import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'expenses_mobile_view.dart';

class ExpensesTabView extends StatelessWidget {
  const ExpensesTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: ExpensesMobileView());
}
