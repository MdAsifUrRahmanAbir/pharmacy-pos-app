import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';
import 'shop_settings_mobile_view.dart';
import 'shop_settings_tab_view.dart';

class ShopSettingsScreen extends StatelessWidget {
  const ShopSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Responsive(
        mobile: ShopSettingsMobileView(),
        tablet: ShopSettingsTabView(),
      ),
    );
  }
}
