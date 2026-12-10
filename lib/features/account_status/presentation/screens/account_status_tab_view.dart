import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'account_status_mobile_view.dart';
import 'account_status_screen.dart';

class AccountStatusTabView extends StatelessWidget {
  final AccountStatusKind kind;

  const AccountStatusTabView({super.key, required this.kind});

  @override
  Widget build(BuildContext context) => TabletFrame(child: AccountStatusMobileView(kind: kind));
}
