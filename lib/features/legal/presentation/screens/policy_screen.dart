import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'policy_mobile_view.dart';
import 'policy_tab_view.dart';

/// What [PolicyScreen] shows — passed as the route's `extra`.
class PolicyArgs {
  final String title;
  final String url;
  const PolicyArgs({required this.title, required this.url});
}

class PolicyScreen extends StatelessWidget {
  final PolicyArgs args;

  const PolicyScreen({super.key, required this.args});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Responsive(
        mobile: PolicyMobileView(args: args),
        tablet: PolicyTabView(args: args),
      ),
    );
  }
}
