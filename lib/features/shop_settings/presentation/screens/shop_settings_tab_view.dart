import 'package:flutter/material.dart';

import '../../../../core/widgets/utility/tablet_frame.dart';
import 'shop_settings_mobile_view.dart';

class ShopSettingsTabView extends StatelessWidget {
  const ShopSettingsTabView({super.key});

  @override
  Widget build(BuildContext context) => const TabletFrame(child: ShopSettingsMobileView());
}
