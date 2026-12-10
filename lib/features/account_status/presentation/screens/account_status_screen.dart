import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'account_status_mobile_view.dart';
import 'account_status_tab_view.dart';

enum AccountStatusKind { disabled, waitingForOwner }

/// Dead ends after sign-in that only the owner (or an admin) can clear:
/// a disabled account, or an employee whose shop has no plan yet.
class AccountStatusScreen extends StatelessWidget {
  final AccountStatusKind kind;

  const AccountStatusScreen({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Responsive(
        mobile: AccountStatusMobileView(kind: kind),
        tablet: AccountStatusTabView(kind: kind),
      ),
    );
  }
}
