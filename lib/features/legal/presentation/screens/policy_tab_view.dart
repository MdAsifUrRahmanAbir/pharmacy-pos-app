import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'policy_mobile_view.dart';
import 'policy_screen.dart';

class PolicyTabView extends StatelessWidget {
  final PolicyArgs args;

  const PolicyTabView({super.key, required this.args});

  @override
  Widget build(BuildContext context) => TabletFrame(child: PolicyMobileView(args: args));
}
