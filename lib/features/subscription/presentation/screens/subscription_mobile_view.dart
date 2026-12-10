import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_info.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/server_clock.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../core/widgets/common/app_card.dart';
import '../../../../core/widgets/common/app_header_bar.dart';
import '../../../../core/widgets/common/circle_icon_button.dart';
import '../../../../core/widgets/common/icon_bubble.dart';
import '../../../../core/widgets/common/menu_tile.dart';
import '../../../../core/widgets/utility/custom_bottom_sheet.dart';
import '../../../../core/widgets/utility/custom_snackbar.dart';
import '../../../../core/widgets/utility/empty_state.dart';
import '../../../../core/widgets/utility/error_state.dart';
import '../../../../core/widgets/utility/fade_slide_in.dart';
import '../../../../core/widgets/utility/skeleton.dart';
import '../../../../routes/route_names.dart';
import '../../../auth/data/repositories/account_repository.dart';
import '../../../common_models/app_config_model.dart';
import '../../../common_models/subscription_models.dart';
import '../../../common_models/tenant_model.dart';
import '../../data/repositories/play_billing_repository.dart';
import '../../data/repositories/subscription_repository.dart';
import '../controllers/purchase_controller.dart';
import '../states/purchase_state.dart';
import '../widgets/current_plan_card.dart';
import '../widgets/manual_payment_sheet.dart';
import '../widgets/plan_card.dart';
import '../widgets/renewal_confirm_dialog.dart';
import '../widgets/trial_card.dart';

/// The shop's Pharmacy POS plan: current status, the one-time free trial and
/// the paid plans (all read from Firestore). For now plans are paid
/// manually (bKash / Nagad) and approved by the Pharmacy POS team. The Google Play
/// purchase flow is built in but hidden until [AppInfo.playBillingEnabled].
/// Employees can look but only the owner can buy.
class SubscriptionMobileView extends ConsumerStatefulWidget {
  const SubscriptionMobileView({super.key});

  @override
  ConsumerState<SubscriptionMobileView> createState() => _SubscriptionMobileViewState();
}

class _SubscriptionMobileViewState extends ConsumerState<SubscriptionMobileView> {
  bool _startingTrial = false;
  String? _buyingPlanId;

  Future<void> _startTrial(TenantModel tenant, SubscriptionPlanModel plan) async {
    if (_startingTrial) return;
    setState(() => _startingTrial = true);
    try {
      await ref.read(subscriptionRepositoryProvider).startTrial(tenant, plan);
      if (mounted) context.go(RouteNames.trialSuccess);
    } catch (e) {
      if (mounted) CustomSnackBar.error(context, getErrorMessage(e));
    } finally {
      if (mounted) setState(() => _startingTrial = false);
    }
  }

  Future<void> _subscribe(TenantModel tenant, SubscriptionPlanModel plan, AppConfigModel config) async {
    // Days still left: show what happens to them before paying.
    final current = ref.read(authSessionControllerProvider).subscription;
    final now = ServerClock.now();
    if (current.isUsableAt(now)) {
      final go = await RenewalConfirmDialog.show(context, current: current, plan: plan, now: now);
      if (!go || !mounted) return;
    }
    if (_isPlay(config)) {
      setState(() => _buyingPlanId = plan.id);
      await ref.read(purchaseControllerProvider.notifier).buy(plan);
      return;
    }
    await CustomBottomSheet.show<void>(
      context,
      title: AppStrings.manualPayTitle,
      child: ManualPaymentSheet(
        planName: plan.name,
        amount: CurrencyFormatter.format(plan.price, symbol: config.subscriptionCurrency.symbol),
        config: config,
        onSubmit: (method, sender, trx) async {
          try {
            await ref.read(subscriptionRepositoryProvider).submitManualPayment(
                  tenant: tenant,
                  plan: plan,
                  currency: config.subscriptionCurrency,
                  method: method,
                  senderNumber: sender,
                  trxId: trx,
                );
            if (!mounted) return;
            Navigator.of(context).pop();
            CustomSnackBar.success(context, AppStrings.paymentSubmitted);
          } catch (e) {
            if (mounted) CustomSnackBar.error(context, getErrorMessage(e));
          }
        },
      ),
    );
  }

  void _listenToPurchases() {
    ref.listen(purchaseControllerProvider, (prev, next) {
      if (next.flow != PurchaseFlow.buying && next.flow != PurchaseFlow.verifying) {
        if (mounted && _buyingPlanId != null) setState(() => _buyingPlanId = null);
      }
      final message = next.message;
      if (message == null || prev?.flow == next.flow) return;
      switch (next.flow) {
        case PurchaseFlow.success:
          CustomSnackBar.success(context, message);
        case PurchaseFlow.error:
          CustomSnackBar.error(context, message);
        default:
          CustomSnackBar.show(context, message);
      }
    });
  }

  static bool _isPlay(AppConfigModel config) =>
      AppInfo.playBillingEnabled && config.paymentMode == PaymentMode.playBilling;

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionControllerProvider);
    final tenant = session.tenant;
    final current = session.subscription;
    final isOwner = session.isOwner;
    final config = ref.watch(appConfigProvider).value ?? const AppConfigModel();
    final isPlay = _isPlay(config);
    final plansAsync = ref.watch(subscriptionPlansProvider);
    final trialPlan = ref.watch(trialPlanProvider);
    final storePrices = isPlay && isOwner
        ? {for (final e in (ref.watch(playProductsProvider).value ?? const {}).entries) e.key: e.value.price}
        : const <String, String>{};
    final purchase = isOwner && isPlay ? ref.watch(purchaseControllerProvider) : const PurchaseState();

    if (AppInfo.playBillingEnabled) _listenToPurchases();

    final canPop = context.canPop();
    final showTrial = isOwner && tenant != null && trialPlan != null && !current.trialUsed;

    return SafeArea(
      child: Column(
        children: [
          AppHeaderBar(
            title: AppStrings.subscription,
            showBack: canPop,
            actions: [
              if (!canPop)
                CircleIconButton(
                  icon: Icons.logout_rounded,
                  iconColor: AppColors.error,
                  onTap: () => ref.read(authSessionControllerProvider.notifier).signOut(),
                ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSizes.mdl, AppSizes.xs, AppSizes.mdl, AppSizes.xl),
              children: [
                if (current.status != SubscriptionStatus.none) ...[
                  FadeSlideIn(child: CurrentPlanCard(subscription: current)),
                  const SizedBox(height: AppSizes.lg),
                ],
                if (!isOwner)
                  const FadeSlideIn(
                    index: 1,
                    child: AppCard(
                      child: Row(
                        children: [
                          IconBubble(icon: Icons.lock_person_outlined),
                          SizedBox(width: AppSizes.smd),
                          Expanded(child: Text(AppStrings.managedByOwner, style: AppTextStyles.body)),
                        ],
                      ),
                    ),
                  )
                else ...[
                  FadeSlideIn(
                    index: 1,
                    child: MenuTile(
                      icon: Icons.history_rounded,
                      title: AppStrings.subscriptionHistory,
                      subtitle: AppStrings.subscriptionHistoryHint,
                      onTap: () => context.push(RouteNames.subscriptionHistory),
                    ),
                  ),
                  const SizedBox(height: AppSizes.lg),
                  if (showTrial) ...[
                    FadeSlideIn(
                      index: 1,
                      child: TrialCard(
                        plan: trialPlan,
                        loading: _startingTrial,
                        onStart: () => _startTrial(tenant, trialPlan),
                      ),
                    ),
                    const SizedBox(height: AppSizes.lg),
                  ],
                  const Text(AppStrings.choosePlan, style: AppTextStyles.titleBold),
                  const SizedBox(height: AppSizes.xs),
                  Text(isPlay ? AppStrings.choosePlanHintPlay : AppStrings.choosePlanHint, style: AppTextStyles.caption),
                  const SizedBox(height: AppSizes.md),
                  ...plansAsync.when(
                    loading: () => [
                      for (var i = 0; i < 3; i++)
                        const Padding(
                          padding: EdgeInsets.only(bottom: AppSizes.smd),
                          child: SkeletonBox(height: 150),
                        ),
                    ],
                    error: (e, _) => [ErrorState(error: e, onRetry: () => ref.invalidate(plansStreamProvider))],
                    data: (plans) => plans.isEmpty || tenant == null
                        ? [const EmptyState(icon: Icons.workspace_premium_outlined, title: AppStrings.noPlans)]
                        : [
                            for (var i = 0; i < plans.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: AppSizes.smd),
                                child: FadeSlideIn(
                                  index: i + 2,
                                  child: PlanCard(
                                    plan: plans[i],
                                    currency: config.subscriptionCurrency,
                                    storePrice: storePrices[plans[i].id],
                                    isCurrent: current.planId == plans[i].id && current.isUsable,
                                    loading: _buyingPlanId == plans[i].id && purchase.busy,
                                    onSubscribe: purchase.busy ? null : () => _subscribe(tenant, plans[i], config),
                                  ),
                                ),
                              ),
                          ],
                  ),
                  if (isPlay)
                    Center(
                      child: TextButton.icon(
                        onPressed: purchase.busy ? null : () => ref.read(purchaseControllerProvider.notifier).restore(),
                        icon: const Icon(Icons.restore_rounded),
                        label: const Text(AppStrings.restorePurchase),
                      ),
                    ),
                ],
                const SizedBox(height: AppSizes.md),
                Text(AppStrings.needHelp, style: AppTextStyles.label.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: AppSizes.sm),
                // Play builds: support only — never another way to pay.
                MenuTile(
                  icon: Icons.chat_rounded,
                  iconColor: AppColors.success,
                  title: 'WhatsApp ${AppInfo.salesWhatsApp}',
                  subtitle: isPlay ? AppStrings.setupSupport : AppStrings.talkToSales,
                  onTap: () => ExternalLauncher.salesWhatsApp(AppStrings.salesHello),
                ),
                const SizedBox(height: AppSizes.sm),
                MenuTile(
                  icon: Icons.language_rounded,
                  title: AppInfo.website,
                  subtitle: AppStrings.visitWebsite,
                  onTap: () => ExternalLauncher.url(AppInfo.websiteUrl),
                ),
                const SizedBox(height: AppSizes.sm),
                MenuTile(
                  icon: Icons.facebook_rounded,
                  iconColor: AppColors.primaryDark,
                  title: AppInfo.facebookShort,
                  subtitle: AppStrings.followUs,
                  onTap: () => ExternalLauncher.url(AppInfo.facebookUrl),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
