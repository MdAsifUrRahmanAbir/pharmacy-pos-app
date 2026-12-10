import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/error_mapper.dart';
import '../../../common_models/subscription_models.dart';
import '../../data/repositories/play_billing_repository.dart';
import '../states/purchase_state.dart';

/// Google Play purchase flow. Listens to Play's purchase stream for the
/// whole session (a purchase can finish after the app was closed), sends
/// each one to the server for verification and reports the outcome for
/// the subscription screen's snackbars.
final purchaseControllerProvider = NotifierProvider<PurchaseController, PurchaseState>(PurchaseController.new);

class PurchaseController extends Notifier<PurchaseState> {
  StreamSubscription<List<PurchaseDetails>>? _sub;

  @override
  PurchaseState build() {
    _sub = ref.read(playBillingRepositoryProvider).purchaseStream.listen(
          _onPurchases,
          onError: (Object e) => state = PurchaseState(flow: PurchaseFlow.error, message: getErrorMessage(e)),
        );
    ref.onDispose(() => _sub?.cancel());
    return const PurchaseState();
  }

  String? get _tenantId => ref.read(currentTenantIdProvider);

  Future<void> buy(SubscriptionPlanModel plan) async {
    final tenantId = _tenantId;
    if (tenantId == null || state.busy) return;
    final billing = ref.read(playBillingRepositoryProvider);
    if (!await billing.isAvailable()) {
      state = const PurchaseState(flow: PurchaseFlow.error, message: AppStrings.billingUnavailable);
      return;
    }
    final products = await ref.read(playProductsProvider.future);
    final details = products[plan.id];
    if (details == null) {
      state = const PurchaseState(flow: PurchaseFlow.error, message: AppStrings.productUnavailable);
      return;
    }
    state = const PurchaseState(flow: PurchaseFlow.buying);
    try {
      await billing.buy(details, tenantId: tenantId);
    } catch (e) {
      state = PurchaseState(flow: PurchaseFlow.error, message: getErrorMessage(e));
    }
  }

  Future<void> restore() async {
    final tenantId = _tenantId;
    if (tenantId == null || state.busy) return;
    final billing = ref.read(playBillingRepositoryProvider);
    if (!await billing.isAvailable()) {
      state = const PurchaseState(flow: PurchaseFlow.error, message: AppStrings.billingUnavailable);
      return;
    }
    state = const PurchaseState(flow: PurchaseFlow.restoring, message: AppStrings.restoreStarted);
    await billing.restore(tenantId: tenantId);
    // Restored purchases (if any) arrive on the stream; otherwise go idle.
    Future<void>.delayed(const Duration(seconds: 8), () {
      if (state.flow == PurchaseFlow.restoring) state = const PurchaseState();
    });
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    final billing = ref.read(playBillingRepositoryProvider);
    for (final p in purchases) {
      switch (p.status) {
        case PurchaseStatus.pending:
          state = const PurchaseState(flow: PurchaseFlow.pending, message: AppStrings.purchasePending);
        case PurchaseStatus.canceled:
          state = const PurchaseState(flow: PurchaseFlow.cancelled, message: AppStrings.purchaseCancelled);
          await billing.complete(p);
        case PurchaseStatus.error:
          state = PurchaseState(flow: PurchaseFlow.error, message: p.error?.message ?? AppStrings.purchaseFailed);
          await billing.complete(p);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final tenantId = _tenantId;
          if (tenantId == null) continue;
          state = const PurchaseState(flow: PurchaseFlow.verifying, message: AppStrings.verifyingPurchase);
          try {
            await billing.verify(p, tenantId: tenantId);
            await billing.complete(p);
            state = const PurchaseState(flow: PurchaseFlow.success, message: AppStrings.purchaseSuccess);
          } catch (e) {
            // Not completed: Play redelivers it and we verify again later.
            state = PurchaseState(flow: PurchaseFlow.error, message: getErrorMessage(e));
          }
      }
    }
  }
}
