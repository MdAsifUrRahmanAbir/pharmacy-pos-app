import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/utils/map_parsers.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/stock_loss_model.dart';

final stockLossesRepositoryProvider = Provider<StockLossesRepository>((ref) {
  return StockLossesRepository(ref.watch(firebaseClientProvider), ref.watch(currentTenantIdProvider) ?? '');
});

class StockLossesRepository {
  final FirebaseClient _client;
  final String _tenantId;
  StockLossesRepository(this._client, this._tenantId);

  /// Losses recorded in `[start, end)`, newest first. Range + orderBy on
  /// the same field — no composite index.
  Stream<List<StockLossModel>> watchBetween(DateTime start, DateTime end) {
    return _client
        .streamCollection(
          FirestoreCollections.stockLosses(_tenantId),
          filters: [
            FirestoreFilter('createdAt', FirestoreOp.isGreaterThanOrEqualTo, toTimestamp(start)),
            FirestoreFilter('createdAt', FirestoreOp.isLessThan, toTimestamp(end)),
          ],
          orderBy: 'createdAt',
          descending: true,
        )
        .map((docs) => docs.map(StockLossModel.fromMap).toList());
  }

  /// Takes [qty] of [product] off the shelf as damaged / expired / waste /
  /// lost, and records it — one atomic batch, so the record and the stock
  /// can never disagree. Expired write-offs take the expired lots first;
  /// everything else first-expiry-first-out. Never more than is on hand.
  Future<void> record({
    required ProductModel product,
    required double qty,
    required StockLossReason reason,
    String note = '',
    String employeeId = '',
    String employeeName = '',
  }) async {
    final take = qty > product.stock ? product.stock : qty;
    if (!product.trackStock || take <= 0.0001) throw const AppFailure(AppStrings.errNoStockToRemove);
    final out = product.takeStock(take, expiredFirst: reason == StockLossReason.expired);
    final now = DateTime.now();
    final loss = StockLossModel(
      id: '',
      productId: product.id,
      productName: product.name,
      unit: product.unit,
      qty: take,
      unitCost: product.cost,
      reason: reason,
      note: note,
      batches: out.taken,
      employeeId: employeeId,
      employeeName: employeeName,
      createdAt: now,
    );
    await _client.runBatch((batch) {
      batch.add(FirestoreCollections.stockLosses(_tenantId), loss.toMap());
      batch.update(FirestoreCollections.productDoc(_tenantId, product.id), {
        ...ProductModel.lotFields(out.remaining),
        'stock': _client.increment(-take),
        'updatedAt': toTimestamp(now),
      });
    });
  }

  /// Undoes a loss recorded by mistake: the stock goes back into the lots
  /// it came from and the record is deleted, in one batch. When the
  /// product was deleted since ([product] null) only the record goes.
  Future<void> undo(StockLossModel loss, {ProductModel? product}) {
    return _client.runBatch((batch) {
      batch.delete(FirestoreCollections.stockLossDoc(_tenantId, loss.id));
      if (product == null) return;
      final lots = product.returnStock(loss.batches, receivedAt: loss.createdAt);
      batch.update(FirestoreCollections.productDoc(_tenantId, product.id), {
        if (product.trackStock) ...ProductModel.lotFields(lots),
        'stock': _client.increment(loss.qty),
        'updatedAt': toTimestamp(DateTime.now()),
      });
    });
  }
}
