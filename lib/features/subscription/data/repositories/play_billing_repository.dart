import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../common_models/subscription_models.dart';
import 'subscription_repository.dart';

final playBillingRepositoryProvider = Provider<PlayBillingRepository>((ref) => PlayBillingRepository());

/// Google Play products for the paid plans, by plan id. Empty when billing
/// isn't available (emulator without Play, iOS without products…) — the
/// plan cards then show the Firestore price.
final playProductsProvider = FutureProvider<Map<String, ProductDetails>>((ref) async {
  final plans = ref.watch(subscriptionPlansProvider).value ?? const <SubscriptionPlanModel>[];
  if (plans.isEmpty) return const {};
  return ref.watch(playBillingRepositoryProvider).loadProducts(plans);
});

/// Google Play Billing for the Play Store build.
///
/// The app never writes a paid subscription itself: after Play reports a
/// purchase, the `verifyPlayPurchase` Cloud Function checks the token with
/// the Play Developer API and updates `tenants/{tid}.subscription`.
class PlayBillingRepository {
  InAppPurchase get _iap => InAppPurchase.instance;

  Stream<List<PurchaseDetails>> get purchaseStream => _iap.purchaseStream;

  Future<bool> isAvailable() async {
    try {
      return await _iap.isAvailable();
    } catch (_) {
      return false;
    }
  }

  /// Matches Play products to plans: a subscription base plan
  /// (`playProductId` + `playBasePlanId`) or a one-time product
  /// (`playProductId` only, e.g. 3 years).
  Future<Map<String, ProductDetails>> loadProducts(List<SubscriptionPlanModel> plans) async {
    if (!await isAvailable()) return const {};
    final ids = {for (final p in plans) if (p.playProductId.isNotEmpty) p.playProductId};
    if (ids.isEmpty) return const {};
    final response = await _iap.queryProductDetails(ids);
    final byPlan = <String, ProductDetails>{};
    for (final details in response.productDetails) {
      if (details is GooglePlayProductDetails) {
        final index = details.subscriptionIndex;
        if (index == null) {
          final plan = plans.where((p) => p.playProductId == details.id && p.isOneTimePurchase).firstOrNull;
          if (plan != null) byPlan[plan.id] = details;
          continue;
        }
        final offer = details.productDetails.subscriptionOfferDetails![index];
        // The base plan itself — promotional offers have an offerId.
        if (offer.offerId != null) continue;
        final plan = plans
            .where((p) => p.playProductId == details.id && p.playBasePlanId == offer.basePlanId)
            .firstOrNull;
        if (plan != null) byPlan[plan.id] = details;
      } else {
        final plan = plans.where((p) => p.playProductId == details.id).firstOrNull;
        if (plan != null) byPlan[plan.id] = details;
      }
    }
    return byPlan;
  }

  /// Opens the Play purchase sheet. The result arrives on [purchaseStream].
  /// [tenantId] is passed as the obfuscated account id so the server can
  /// check the purchase belongs to this shop.
  Future<void> buy(ProductDetails details, {required String tenantId}) async {
    final PurchaseParam param;
    if (details is GooglePlayProductDetails) {
      final index = details.subscriptionIndex;
      param = GooglePlayPurchaseParam(
        productDetails: details,
        applicationUserName: tenantId,
        offerToken: index == null ? null : details.productDetails.subscriptionOfferDetails![index].offerIdToken,
      );
    } else {
      param = PurchaseParam(productDetails: details, applicationUserName: tenantId);
    }
    final started = await _iap.buyNonConsumable(purchaseParam: param);
    if (!started) throw const AppFailure(AppStrings.purchaseFailed);
  }

  Future<void> restore({required String tenantId}) => _iap.restorePurchases(applicationUserName: tenantId);

  /// Server-side check + subscription update. Throws [AppFailure].
  Future<void> verify(PurchaseDetails purchase, {required String tenantId}) async {
    try {
      await FirebaseFunctions.instance.httpsCallable('verifyPlayPurchase').call<Object?>({
        'tenantId': tenantId,
        'productId': purchase.productID,
        'purchaseToken': purchase.verificationData.serverVerificationData,
      });
    } on FirebaseFunctionsException catch (e) {
      throw AppFailure(e.message ?? AppStrings.purchaseFailed);
    }
  }

  Future<void> complete(PurchaseDetails purchase) async {
    if (purchase.pendingCompletePurchase) await _iap.completePurchase(purchase);
  }
}
