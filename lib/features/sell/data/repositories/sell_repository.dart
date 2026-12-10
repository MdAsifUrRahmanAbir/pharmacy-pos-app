import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/map_parsers.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/sale_model.dart';

final sellRepositoryProvider = Provider<SellRepository>((ref) {
  return SellRepository(ref.watch(firebaseClientProvider), ref.watch(currentTenantIdProvider) ?? '');
});

class SellRepository {
  final FirebaseClient _client;
  final String _tenantId;
  SellRepository(this._client, this._tenantId);

  /// `INV-261024-153012-47` — date-time stamp plus two random digits.
  /// Generated on the device so selling works offline.
  static String newInvoiceNo(DateTime at) {
    final suffix = Random().nextInt(90) + 10;
    return 'INV-${DateFormatter.stamp(at)}-$suffix';
  }

  /// Saves the sale and, in the same atomic batch, reduces stock for every
  /// tracked product and bumps the customer's totals. Returns the saved
  /// sale with its id.
  ///
  /// Stock leaves the shelf first-expiry-first-out: each line records
  /// which lots it took (printed on the invoice, used to undo a void).
  /// [products] = the current catalog, by id.
  Future<SaleModel> completeSale(SaleModel draft, {required Map<String, ProductModel> products}) async {
    // Work out lot allocations on the current catalog first.
    final working = {...products};
    final touched = <String, double>{};
    final items = <SaleItem>[];
    for (final item in draft.items) {
      final product = item.isCustom ? null : working[item.productId];
      if (product == null || !product.trackStock) {
        items.add(item);
        continue;
      }
      final take = product.takeStock(item.qty);
      items.add(item.withBatches(take.taken));
      working[product.id] = product.copyWith(stock: product.stock - item.qty, batches: take.remaining);
      touched[product.id] = (touched[product.id] ?? 0) + item.qty;
    }
    final sale = draft.copyWith(items: items);

    late String id;
    await _client.runBatch((batch) {
      id = batch.add(FirestoreCollections.sales(_tenantId), sale.toMap());

      touched.forEach((productId, qty) {
        batch.update(FirestoreCollections.productDoc(_tenantId, productId), {
          ...ProductModel.lotFields(working[productId]!.batches),
          'stock': _client.increment(-qty),
          'updatedAt': toTimestamp(sale.createdAt),
        });
      });

      if (sale.hasCustomer) {
        batch.update(FirestoreCollections.customerDoc(_tenantId, sale.customerId), {
          'totalSpent': _client.increment(sale.total),
          'totalDue': _client.increment(sale.due),
          'visits': _client.increment(1),
          'lastPurchaseAt': toTimestamp(sale.createdAt),
        });
      }
    });
    return sale.copyWith(id: id);
  }
}
