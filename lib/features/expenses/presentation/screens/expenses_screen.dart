import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'expenses_mobile_view.dart';
import 'expenses_tab_view.dart';

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: ExpensesMobileView(),
        tablet: ExpensesTabView(),
      ),
    );
  }
}
