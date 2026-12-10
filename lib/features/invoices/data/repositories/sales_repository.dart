import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/map_parsers.dart';
import '../../../common_models/payment_method_model.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/sale_model.dart';

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository(ref.watch(firebaseClientProvider), ref.watch(currentTenantIdProvider) ?? '');
});

/// Latest invoices for the Invoices tab and dashboard "recent sales".
final recentSalesProvider = StreamProvider<List<SaleModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(salesRepositoryProvider).watchRecentSales(limit: 300);
});

final saleProvider = StreamProvider.autoDispose.family<SaleModel?, String>((ref, id) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(salesRepositoryProvider).watchSale(id);
});

class SalesRepository {
  final FirebaseClient _client;
  final String _tenantId;
  SalesRepository(this._client, this._tenantId);

  Stream<List<SaleModel>> watchRecentSales({int limit = 300}) {
    return _client
        .streamCollection(FirestoreCollections.sales(_tenantId), orderBy: 'createdAt', descending: true, limit: limit)
        .map((docs) => docs.map(SaleModel.fromMap).toList());
  }

  /// Sales in `[start, end)`. Range + orderBy on the same field needs no
  /// composite index.
  Stream<List<SaleModel>> watchSalesBetween(DateTime start, DateTime end) {
    return _client
        .streamCollection(
          FirestoreCollections.sales(_tenantId),
          filters: [
            FirestoreFilter('createdAt', FirestoreOp.isGreaterThanOrEqualTo, toTimestamp(start)),
            FirestoreFilter('createdAt', FirestoreOp.isLessThan, toTimestamp(end)),
          ],
          orderBy: 'createdAt',
          descending: true,
        )
        .map((docs) => docs.map(SaleModel.fromMap).toList());
  }

  Stream<SaleModel?> watchSale(String id) {
    return _client
        .streamDocument(FirestoreCollections.saleDoc(_tenantId, id))
        .map((doc) => doc == null ? null : SaleModel.fromMap(doc));
  }

  /// Collects (part of) an invoice's due amount and lowers the customer's
  /// outstanding balance in the same atomic commit.
  Future<void> receivePayment({
    required SaleModel sale,
    required double amount,
    required PaymentMethodModel method,
  }) async {
    final pay = amount.clamp(0, sale.due).toDouble();
    if (pay <= 0) return;
    final customerExists = await _customerExists(sale);
    final now = toTimestamp(DateTime.now());
    await _client.runBatch((batch) {
      batch.update(FirestoreCollections.saleDoc(_tenantId, sale.id), {
        'paid': _client.increment(pay),
        'due': _client.increment(-pay),
        'payments': _client.arrayUnion([
          {'amount': pay, 'method': method.type.key, 'methodId': method.id, 'methodName': method.name, 'at': now},
        ]),
        'lastPaymentMethod': method.type.key,
        'lastPaymentAt': now,
      });
      if (customerExists) {
        batch.update(FirestoreCollections.customerDoc(_tenantId, sale.customerId), {
          'totalDue': _client.increment(-pay),
        });
      }
    });
  }

  /// Deletes an invoice and reverses its effects: stock goes back on the
  /// shelf (into the lots it came from) and the customer's totals are
  /// reduced. [products] = the current catalog, by id.
  Future<void> voidSale(SaleModel sale, {required Map<String, ProductModel> products}) async {
    final customerExists = await _customerExists(sale);

    // Put each line back into its original lots.
    final working = <String, ProductModel>{};
    final restored = <String, double>{};
    for (final item in sale.items) {
      final product = item.isCustom ? null : (working[item.productId] ?? products[item.productId]);
      if (product == null) continue;
      restored[product.id] = (restored[product.id] ?? 0) + item.qty;
      if (!product.trackStock || item.batches.isEmpty) {
        working[product.id] = product.copyWith(stock: product.stock + item.qty);
        continue;
      }
      final lots = product.returnStock(item.batches, receivedAt: sale.createdAt);
      working[product.id] = product.copyWith(stock: product.stock + item.qty, batches: lots);
    }

    await _client.runBatch((batch) {
      batch.delete(FirestoreCollections.saleDoc(_tenantId, sale.id));
      restored.forEach((productId, qty) {
        final product = working[productId]!;
        batch.update(FirestoreCollections.productDoc(_tenantId, productId), {
          if (product.trackStock) ...ProductModel.lotFields(product.stockBatches),
          'stock': _client.increment(qty),
        });
      });
      if (customerExists) {
        batch.update(FirestoreCollections.customerDoc(_tenantId, sale.customerId), {
          'totalSpent': _client.increment(-sale.total),
          'totalDue': _client.increment(-sale.due),
          'visits': _client.increment(-1),
        });
      }
    });
  }

  /// A customer may have been deleted after the sale; updating a missing
  /// doc would fail the whole batch, so check first (served from cache
  /// when offline).
  Future<bool> _customerExists(SaleModel sale) async {
    if (!sale.hasCustomer) return false;
    try {
      return await _client.getDocument(FirestoreCollections.customerDoc(_tenantId, sale.customerId)) != null;
    } catch (_) {
      return false;
    }
  }
}
