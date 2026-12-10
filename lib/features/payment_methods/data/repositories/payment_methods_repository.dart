import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../common_models/payment_method_model.dart';

final paymentMethodsRepositoryProvider = Provider<PaymentMethodsRepository>((ref) {
  return PaymentMethodsRepository(ref.watch(firebaseClientProvider), ref.watch(currentTenantIdProvider) ?? '');
});

/// What the owner saved (empty until the first change).
final savedPaymentMethodsProvider = StreamProvider<List<PaymentMethodModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(paymentMethodsRepositoryProvider).watchMethods();
});

/// Every method of the shop, in display order — the saved list, or the
/// defaults when the owner hasn't changed anything yet.
final paymentMethodsProvider = Provider<List<PaymentMethodModel>>((ref) {
  final saved = ref.watch(savedPaymentMethodsProvider).value ?? const [];
  return saved.isEmpty ? PaymentMethodModel.defaults : ([...saved]..sort(PaymentMethodModel.compare));
});

/// The methods offered at checkout and when collecting dues.
final activePaymentMethodsProvider = Provider<List<PaymentMethodModel>>((ref) {
  final active = ref.watch(paymentMethodsProvider).where((m) => m.active).toList();
  return active.isEmpty ? [PaymentMethodModel.defaults.first] : active;
});

class PaymentMethodsRepository {
  final FirebaseClient _client;
  final String _tenantId;
  PaymentMethodsRepository(this._client, this._tenantId);

  Stream<List<PaymentMethodModel>> watchMethods() {
    return _client
        .streamCollection(FirestoreCollections.paymentMethods(_tenantId))
        .map((docs) => docs.map(PaymentMethodModel.fromMap).toList());
  }

  /// Adds (empty [PaymentMethodModel.id]) or updates [method].
  ///
  /// [current] is the list on screen. While it is still the built-in
  /// defaults, they are written in the same batch, so the shop's list
  /// becomes real in one step and never loses a method.
  Future<void> save(PaymentMethodModel method, {required List<PaymentMethodModel> current}) {
    final now = DateTime.now();
    return _client.runBatch((batch) {
      _seedDefaults(batch, current, skipId: method.id);
      // New methods and not-yet-saved defaults get a real creation date.
      final isNew = method.id.isEmpty || method.createdAt.millisecondsSinceEpoch == 0;
      final data = method.copyWith(createdAt: isNew ? now : null, updatedAt: now).toMap();
      if (method.id.isEmpty) {
        batch.add(FirestoreCollections.paymentMethods(_tenantId), data);
      } else {
        batch.set(FirestoreCollections.paymentMethodDoc(_tenantId, method.id), data);
      }
    });
  }

  /// Old invoices keep the method's name, so deleting is safe.
  Future<void> delete(PaymentMethodModel method, {required List<PaymentMethodModel> current}) {
    return _client.runBatch((batch) {
      _seedDefaults(batch, current, skipId: method.id);
      batch.delete(FirestoreCollections.paymentMethodDoc(_tenantId, method.id));
    });
  }

  void _seedDefaults(FirebaseBatchScope batch, List<PaymentMethodModel> current, {required String skipId}) {
    if (!identical(current, PaymentMethodModel.defaults)) return;
    final now = DateTime.now();
    for (final m in PaymentMethodModel.defaults) {
      if (m.id == skipId) continue;
      batch.set(
        FirestoreCollections.paymentMethodDoc(_tenantId, m.id),
        m.copyWith(createdAt: now, updatedAt: now).toMap(),
      );
    }
  }
}
