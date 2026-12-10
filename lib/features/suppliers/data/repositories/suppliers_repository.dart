import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/map_parsers.dart';
import '../../../common_models/payment_method_model.dart';
import '../../../common_models/supplier_model.dart';
import '../../../common_models/supplier_transaction_model.dart';

final suppliersRepositoryProvider = Provider<SuppliersRepository>((ref) {
  return SuppliersRepository(ref.watch(firebaseClientProvider), ref.watch(currentTenantIdProvider) ?? '');
});

final suppliersStreamProvider = StreamProvider<List<SupplierModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(suppliersRepositoryProvider).watchSuppliers();
});

final supplierProvider = StreamProvider.autoDispose.family<SupplierModel?, String>((ref, id) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(suppliersRepositoryProvider).watchSupplier(id);
});

final supplierTransactionsProvider =
    StreamProvider.autoDispose.family<List<SupplierTransactionModel>, String>((ref, id) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(suppliersRepositoryProvider).watchTransactions(id);
});

/// Suppliers and their ledger (`supplier_transactions`). Every entry moves
/// the supplier's `balance` / totals with atomic increments in the same
/// commit, so it stays right offline and across devices.
class SuppliersRepository {
  final FirebaseClient _client;
  final String _tenantId;
  SuppliersRepository(this._client, this._tenantId);

  Stream<List<SupplierModel>> watchSuppliers() {
    return _client
        .streamCollection(FirestoreCollections.suppliers(_tenantId), orderBy: 'nameLower')
        .map((docs) => docs.map(SupplierModel.fromMap).toList());
  }

  Stream<SupplierModel?> watchSupplier(String id) {
    return _client
        .streamDocument(FirestoreCollections.supplierDoc(_tenantId, id))
        .map((doc) => doc == null ? null : SupplierModel.fromMap(doc));
  }

  /// Newest first. Sorted on the device so no composite index is needed.
  Stream<List<SupplierTransactionModel>> watchTransactions(String supplierId) {
    return _client
        .streamCollection(
          FirestoreCollections.supplierTransactions(_tenantId),
          filters: [FirestoreFilter('supplierId', FirestoreOp.isEqualTo, supplierId)],
        )
        .map((docs) => docs.map(SupplierTransactionModel.fromMap).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  /// Creates the supplier; [openingDue] (what the shop already owes) is
  /// recorded as the first purchase entry.
  Future<SupplierModel> addSupplier(SupplierModel supplier, {double openingDue = 0}) async {
    late String id;
    await _client.runBatch((batch) {
      id = batch.add(FirestoreCollections.suppliers(_tenantId), supplier.toNewMap());
      if (openingDue > 0) {
        _writeEntry(
          batch,
          SupplierTransactionModel(
            id: '',
            supplierId: id,
            type: SupplierTxnType.purchase,
            amount: openingDue,
            paid: 0,
            note: AppStrings.openingBalance,
            createdAt: DateTime.now(),
          ),
        );
      }
    });
    return supplier.copyWith(id: id);
  }

  Future<void> updateSupplier(SupplierModel supplier) {
    return _client.updateDocument(FirestoreCollections.supplierDoc(_tenantId, supplier.id), supplier.toProfileMap());
  }

  /// Removes the supplier and their ledger. Products keep their stock.
  Future<void> deleteSupplier(String id) async {
    final entries = await _client.getCollection(
      FirestoreCollections.supplierTransactions(_tenantId),
      filters: [FirestoreFilter('supplierId', FirestoreOp.isEqualTo, id)],
    );
    // A Firestore batch holds at most 500 writes.
    const chunk = 450;
    for (var i = 0; i < entries.length; i += chunk) {
      final part = entries.skip(i).take(chunk).toList();
      await _client.runBatch((batch) {
        for (final e in part) {
          batch.delete(FirestoreCollections.supplierTransactionDoc(_tenantId, e['id'] as String));
        }
      });
    }
    await _client.deleteDocument(FirestoreCollections.supplierDoc(_tenantId, id));
  }

  /// Pays off due ([SupplierTxnType.payment]) or pays ahead
  /// ([SupplierTxnType.advance]). Paying more than the due leaves the
  /// extra as advance.
  Future<void> recordPayment({
    required SupplierModel supplier,
    required SupplierTxnType type,
    required double amount,
    PaymentMethodModel? method,
    String note = '',
  }) {
    if (amount <= 0) return Future.value();
    return _client.runBatch((batch) {
      _writeEntry(
        batch,
        SupplierTransactionModel(
          id: '',
          supplierId: supplier.id,
          type: type,
          amount: amount,
          paid: amount,
          methodId: method?.id ?? '',
          methodName: method?.name ?? '',
          note: note,
          createdAt: DateTime.now(),
        ),
      );
    });
  }

  /// A purchase / bill on its own (not tied to a product).
  Future<void> recordPurchase(SupplierPurchase purchase) {
    if (purchase.isEmpty) return Future.value();
    return _client.runBatch((batch) => writePurchase(batch, purchase));
  }

  /// Adds a purchase entry to [batch] — used by the products repository so
  /// the stock and the supplier's balance change in one commit.
  void writePurchase(
    FirebaseBatchScope batch,
    SupplierPurchase purchase, {
    String productId = '',
    String productName = '',
    double qty = 0,
    String unit = '',
  }) {
    if (purchase.isEmpty) return;
    final paid = purchase.paid.clamp(0, purchase.amount).toDouble();
    _writeEntry(
      batch,
      SupplierTransactionModel(
        id: '',
        supplierId: purchase.supplier.id,
        type: SupplierTxnType.purchase,
        amount: purchase.amount,
        paid: paid,
        methodId: paid > 0 ? (purchase.method?.id ?? '') : '',
        methodName: paid > 0 ? (purchase.method?.name ?? '') : '',
        note: purchase.note,
        productId: productId,
        productName: productName,
        qty: qty,
        unit: unit,
        createdAt: DateTime.now(),
      ),
    );
  }

  /// Deletes an entry and reverses its effect on the supplier.
  Future<void> deleteTransaction(SupplierTransactionModel t) {
    return _client.runBatch((batch) {
      batch.delete(FirestoreCollections.supplierTransactionDoc(_tenantId, t.id));
      batch.update(FirestoreCollections.supplierDoc(_tenantId, t.supplierId), {
        'balance': _client.increment(-t.balanceDelta),
        if (t.type == SupplierTxnType.purchase) 'totalPurchased': _client.increment(-t.amount),
        'totalPaid': _client.increment(-t.cashOut),
      });
    });
  }

  void _writeEntry(FirebaseBatchScope batch, SupplierTransactionModel t) {
    batch.add(FirestoreCollections.supplierTransactions(_tenantId), t.toMap());
    batch.update(FirestoreCollections.supplierDoc(_tenantId, t.supplierId), {
      'balance': _client.increment(t.balanceDelta),
      if (t.type == SupplierTxnType.purchase) 'totalPurchased': _client.increment(t.amount),
      if (t.cashOut > 0) 'totalPaid': _client.increment(t.cashOut),
      'lastTransactionAt': toTimestamp(t.createdAt),
    });
  }
}
