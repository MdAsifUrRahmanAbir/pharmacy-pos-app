import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_info.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/menu_tile.dart';
import '../../../../core/widgets/utility/confirm_dialog.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../routes/route_names.dart';
import '../../../common_models/app_user_model.dart';
import '../../../common_models/shop_settings_model.dart';
import '../../../common_models/subscription_models.dart';
import '../../../shop_settings/data/repositories/shop_settings_repository.dart';
import '../../../subscription/data/repositories/subscription_repository.dart';
import '../widgets/shop_profile_card.dart';

/// More tab: shop profile plus links to every secondary screen.
class MoreMobileView extends ConsumerWidget {
  const MoreMobileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shop = ref.watch(shopSettingsProvider).value ?? const ShopSettingsModel();
    final session = ref.watch(authSessionControllerProvider);
    final user = session.user;
    final isOwner = session.isOwner;
    final canManage = session.canManageShop;
    final sub = ref.watch(shopSubscriptionProvider).value;

    final sections = <(String, List<MenuTile>)>[
      (
        AppStrings.manage,
        [
          MenuTile(
            icon: Icons.people_outline_rounded,
            title: AppStrings.customers,
            subtitle: AppStrings.customersMenuHint,
            onTap: () => context.push(RouteNames.customers),
          ),
          if (canManage)
            MenuTile(
              icon: Icons.local_shipping_outlined,
              title: AppStrings.suppliers,
              subtitle: AppStrings.suppliersMenuHint,
              iconColor: AppColors.primaryDark,
              onTap: () => context.push(RouteNames.suppliers),
            ),
          if (canManage)
            MenuTile(
              icon: Icons.account_balance_wallet_outlined,
              title: AppStrings.expenses,
              subtitle: AppStrings.expensesMenuHint,
              iconColor: AppColors.error,
              onTap: () => context.push(RouteNames.expenses),
            ),
          if (canManage)
            MenuTile(
              icon: Icons.broken_image_outlined,
              title: AppStrings.damageWaste,
              subtitle: AppStrings.damageWasteMenuHint,
              iconColor: AppColors.warning,
              onTap: () => context.push(RouteNames.stockLosses),
            ),
          if (isOwner)
            MenuTile(
              icon: Icons.badge_outlined,
              title: AppStrings.employees,
              subtitle: AppStrings.employeesMenuHint,
              iconColor: AppColors.success,
              onTap: () => context.push(RouteNames.employees),
            ),
        ],
      ),
      if (canManage)
        (
          AppStrings.insights,
          [
            MenuTile(
              icon: Icons.bar_chart_rounded,
              title: AppStrings.salesReport,
              subtitle: AppStrings.reportsMenuHint,
              iconColor: AppColors.warning,
              onTap: () => context.push(RouteNames.reports),
            ),
            MenuTile(
              icon: Icons.auto_awesome_rounded,
              title: AppStrings.smartInsights,
              subtitle: AppStrings.smartInsightsMenuHint,
              iconColor: AppColors.primary,
              onTap: () => context.push(RouteNames.insights),
            ),
          ],
        ),
      (
        AppStrings.settings,
        [
          if (isOwner) ...[
            MenuTile(
              icon: Icons.storefront_outlined,
              title: AppStrings.shopSettings,
              subtitle: AppStrings.shopSettingsMenuHint,
              onTap: () => context.push(RouteNames.shopSettings),
            ),
            MenuTile(
              icon: Icons.account_balance_wallet_outlined,
              title: AppStrings.paymentMethods,
              subtitle: AppStrings.paymentMethodsMenuHint,
              iconColor: AppColors.success,
              onTap: () => context.push(RouteNames.paymentMethods),
            ),
            MenuTile(
              icon: Icons.workspace_premium_outlined,
              title: AppStrings.subscription,
              subtitle: _subscriptionHint(sub),
              iconColor: AppColors.accentWarm,
              onTap: () => context.push(RouteNames.subscription),
            ),
          ],
          if (user != null)
            MenuTile(
              icon: Icons.account_circle_outlined,
              title: '${AppStrings.account} · ${_roleLabel(user.role)}',
              subtitle: [user.name, user.email].where((v) => v.isNotEmpty).join(' · '),
              iconColor: AppColors.primaryDark,
            ),
          MenuTile(
            icon: Icons.logout_rounded,
            title: AppStrings.signOut,
            subtitle: user == null ? null : '${AppStrings.signedInAs} ${user.email}',
            iconColor: AppColors.error,
            onTap: () => _logout(context, ref),
          ),
        ],
      ),
    ];

    var index = 0;
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const AppHeaderBar(title: AppStrings.more, showBack: false),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.xl),
              children: [
                FadeSlideIn(
                  child: ShopProfileCard(
                    shop: shop,
                    onTap: isOwner ? () => context.push(RouteNames.shopSettings) : null,
                  ),
                ),
                for (final (title, tiles) in sections) ...[
                  const SizedBox(height: AppSizes.lg),
                  Text(title, style: AppTextStyles.label.copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: AppSizes.sm),
                  for (final tile in tiles)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSizes.sm),
                      child: FadeSlideIn(index: ++index, child: tile),
                    ),
                ],
                const SizedBox(height: AppSizes.lg),
                const Center(
                  child: Text('${AppInfo.appName} · v${AppInfo.version}', style: AppTextStyles.caption),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _subscriptionHint(ShopSubscriptionModel? sub) {
    if (sub == null) return AppStrings.subscriptionMenuHint;
    final days = sub.daysLeft;
    return switch (sub.effectiveStatus) {
      SubscriptionStatus.expired => AppStrings.subExpiredRenew,
      SubscriptionStatus.none => AppStrings.subscriptionMenuHint,
      _ when days != null => '${sub.planName} · $days ${AppStrings.daysLeft}',
      _ => sub.planName,
    };
  }

  static String _roleLabel(AppRole role) => switch (role) {
        AppRole.owner => AppStrings.roleOwner,
        AppRole.manager => AppStrings.roleManager,
        AppRole.cashier => AppStrings.roleCashier,
        AppRole.staff => AppStrings.roleStaff,
      };

  /// Confirm, then clear the cart and sign out — the router goes to Welcome.
  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await ConfirmDialog.show(
      context,
      title: AppStrings.signOutTitle,
      message: AppStrings.signOutMessage,
      confirmLabel: AppStrings.signOut,
    );
    if (!ok) return;
    await ref.read(authSessionControllerProvider.notifier).signOut();
  }
}
