import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/network/firebase_client_exception.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/utils/map_parsers.dart';
import '../../../../core/utils/server_clock.dart';
import '../../../common_models/app_config_model.dart';
import '../../../common_models/subscription_history_model.dart';
import '../../../common_models/subscription_models.dart';
import '../../../common_models/tenant_model.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  return SubscriptionRepository(ref.watch(firebaseClientProvider));
});

/// Every active plan from Firestore (trial included), sorted by `sortOrder`.
final plansStreamProvider = StreamProvider<List<SubscriptionPlanModel>>((ref) {
  return ref.watch(subscriptionRepositoryProvider).watchPlans();
});

/// Paid plans only (monthly, half-yearly, yearly, 3 years…).
final subscriptionPlansProvider = Provider<AsyncValue<List<SubscriptionPlanModel>>>((ref) {
  return ref.watch(plansStreamProvider).whenData((plans) => plans.where((p) => !p.isTrial).toList());
});

/// The free-trial plan, when it's offered.
final trialPlanProvider = Provider<SubscriptionPlanModel?>((ref) {
  final plans = ref.watch(plansStreamProvider).value ?? const <SubscriptionPlanModel>[];
  return plans.where((p) => p.isTrial).firstOrNull;
});

/// This shop's current plan (from the session's tenant doc).
final shopSubscriptionProvider = Provider<AsyncValue<ShopSubscriptionModel>>((ref) {
  final tenant = ref.watch(authSessionControllerProvider.select((s) => s.tenant));
  return tenant == null ? const AsyncLoading() : AsyncData(tenant.subscription);
});

/// Manual payments this shop submitted (raw docs).
final _paymentRequestsProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final tid = ref.watch(currentTenantIdProvider);
  if (tid == null) return const Stream.empty();
  return ref.watch(subscriptionRepositoryProvider).watchPaymentRequests(tid);
});

/// Google Play purchase events for this shop (raw docs).
final _playHistoryProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final tid = ref.watch(currentTenantIdProvider);
  if (tid == null) return const Stream.empty();
  return ref.watch(subscriptionRepositoryProvider).watchPlayHistory(tid);
});

/// Subscription history, newest first: trial, manual payments and Google
/// Play purchases together.
final subscriptionHistoryProvider = Provider<AsyncValue<List<SubscriptionHistoryEntry>>>((ref) {
  final requests = ref.watch(_paymentRequestsProvider);
  final play = ref.watch(_playHistoryProvider);
  final sub = ref.watch(authSessionControllerProvider.select((s) => s.subscription));
  if (requests.hasError) return AsyncError(requests.error!, requests.stackTrace ?? StackTrace.current);
  if (play.hasError) return AsyncError(play.error!, play.stackTrace ?? StackTrace.current);
  if (!requests.hasValue || !play.hasValue) return const AsyncLoading();
  return AsyncData(SubscriptionHistoryEntry.merge(
    paymentRequests: requests.requireValue,
    playEvents: play.requireValue,
    subscription: sub,
    now: ServerClock.now(),
  ));
});

class SubscriptionRepository {
  final FirebaseClient _client;
  SubscriptionRepository(this._client);

  Stream<List<Map<String, dynamic>>> watchPaymentRequests(String tenantId) =>
      _client.streamCollection(FirestoreCollections.paymentRequests(tenantId));

  Stream<List<Map<String, dynamic>>> watchPlayHistory(String tenantId) =>
      _client.streamCollection(FirestoreCollections.subscriptionHistory(tenantId));

  Stream<List<SubscriptionPlanModel>> watchPlans() {
    // Sorted on the device: a handful of docs, and no composite index needed.
    return _client.streamCollection(FirestoreCollections.subscriptionPlans).map((docs) {
      final plans = docs.map(SubscriptionPlanModel.fromMap).where((p) => p.active).toList()
        ..sort((a, b) {
          final c = a.sortOrder.compareTo(b.sortOrder);
          return c != 0 ? c : a.durationDays.compareTo(b.durationDays);
        });
      return plans;
    });
  }

  /// Starts the one free trial a shop gets — once per shop, once per phone
  /// number and once per email address.
  ///
  /// `trial_claims/{phone}` and `trial_claims/{email}` are created in the
  /// same commit as the trial. A claim that belongs to another shop means
  /// that phone or email already had a trial.
  Future<void> startTrial(TenantModel tenant, SubscriptionPlanModel plan) async {
    if (tenant.subscription.trialUsed) throw const AppFailure(AppStrings.errTrialUsed);
    if (tenant.phone.isEmpty) throw const AppFailure(AppStrings.errTrialNeedsPhone);
    final email = tenant.email.trim().toLowerCase();
    final keys = [
      (FirestoreCollections.trialClaimDoc(tenant.phone), AppStrings.errTrialPhoneUsed),
      if (email.isNotEmpty) (FirestoreCollections.trialClaimDoc(email), AppStrings.errTrialEmailUsed),
    ];

    // Which claims already exist (and are this shop's own, from an earlier
    // half-finished attempt)?
    final ownClaims = <String>{};
    for (final (path, usedMessage) in keys) {
      final Map<String, dynamic>? claim;
      try {
        claim = await _client.getDocument(path, fromServer: true);
      } on FirebaseClientException catch (e) {
        if (e.code == 'permission-denied') throw AppFailure(usedMessage);
        rethrow;
      }
      if (claim == null) continue;
      if (parseString(claim['tenantId']) != tenant.id) throw AppFailure(usedMessage);
      ownClaims.add(path);
    }

    final expiresAt = ServerClock.now().add(Duration(days: plan.durationDays));
    try {
      await _client.runBatch((batch) {
        for (final (path, _) in keys) {
          if (!ownClaims.contains(path)) {
            batch.set(path, {'tenantId': tenant.id, 'claimedAt': _client.serverTimestamp()});
          }
        }
        batch.update(FirestoreCollections.tenantDoc(tenant.id), {
          'subscription': {
            'planId': plan.id,
            'planName': plan.name,
            'status': SubscriptionStatus.trial.key,
            'startedAt': _client.serverTimestamp(),
            'expiresAt': toTimestamp(expiresAt),
            'maxEmployees': plan.maxEmployees,
            'trialStartedAt': _client.serverTimestamp(),
            'source': SubscriptionSource.trial.key,
            'playPurchaseToken': null,
          },
          'updatedAt': _client.serverTimestamp(),
        });
      }, waitForServer: true);
    } on FirebaseClientException catch (e) {
      if (e.code != 'permission-denied') rethrow;
      // Rejected by the security rules. Only call it "already used" when a
      // claim really belongs to another shop now (taken between the check
      // and the commit); otherwise the server rules are out of date or the
      // shop data is off — say so instead of blaming the phone number.
      for (final (path, usedMessage) in keys) {
        final claim = await _client.getDocument(path, fromServer: true);
        if (claim != null && parseString(claim['tenantId']) != tenant.id) throw AppFailure(usedMessage);
      }
      throw const AppFailure(AppStrings.errTrialRejected);
    }
  }

  /// Manual mode only (APKs outside Google Play): records the payment for
  /// an admin to approve and marks the shop as waiting.
  Future<void> submitManualPayment({
    required TenantModel tenant,
    required SubscriptionPlanModel plan,
    required SubscriptionCurrency currency,
    required String method,
    required String senderNumber,
    required String trxId,
  }) {
    return _client.runBatch((batch) {
      batch.add(FirestoreCollections.paymentRequests(tenant.id), {
        'planId': plan.id,
        'planName': plan.name,
        'amount': plan.price,
        'currency': currency.code,
        'method': method,
        'senderNumber': senderNumber.trim(),
        'trxId': trxId.trim(),
        'status': 'pending',
        'createdAt': _client.serverTimestamp(),
      });
      batch.update(FirestoreCollections.tenantDoc(tenant.id), {
        'subscription.status': SubscriptionStatus.pendingPayment.key,
        'updatedAt': _client.serverTimestamp(),
      });
    }, waitForServer: true);
  }
}
