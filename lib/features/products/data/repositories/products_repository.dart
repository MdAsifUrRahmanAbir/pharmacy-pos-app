import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/utils/map_parsers.dart';
import '../../../common_models/product_model.dart';
import '../../../common_models/stock_batch.dart';

final productsRepositoryProvider = Provider<ProductsRepository>((ref) {
  return ProductsRepository(ref.watch(firebaseClientProvider), ref.watch(currentTenantIdProvider) ?? '');
});

/// Live product catalog — the POS grid, products tab and dashboard all
/// listen to this single stream.
final productsStreamProvider = StreamProvider<List<ProductModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(productsRepositoryProvider).watchProducts();
});

/// Extra writes committed together with a product change; gets the
/// product's id.
typedef AlsoWrite = void Function(FirebaseBatchScope batch, String productId);

class ProductsRepository {
  final FirebaseClient _client;
  final String _tenantId;
  ProductsRepository(this._client, this._tenantId);

  Stream<List<ProductModel>> watchProducts() {
    return _client
        .streamCollection(FirestoreCollections.products(_tenantId), orderBy: 'nameLower')
        .map((docs) => docs.map(ProductModel.fromMap).toList());
  }

  /// [also] adds more writes (e.g. the supplier purchase) to the same
  /// commit; it gets the new product's id.
  Future<ProductModel> addProduct(ProductModel product, {AlsoWrite? also}) async {
    await _ensureBarcodeIsFree(product.barcode);
    final draft = product.copyWith(updatedAt: DateTime.now());
    if (also == null) {
      final id = await _client.addDocument(FirestoreCollections.products(_tenantId), draft.toMap());
      return draft.copyWith(id: id);
    }
    late String id;
    await _client.runBatch((batch) {
      id = batch.add(FirestoreCollections.products(_tenantId), draft.toMap());
      also(batch, id);
    });
    return draft.copyWith(id: id);
  }

  Future<void> updateProduct(ProductModel product) async {
    await _ensureBarcodeIsFree(product.barcode, exceptId: product.id);
    final data = product.copyWith(updatedAt: DateTime.now()).toMap()..remove('createdAt');
    await _client.updateDocument(FirestoreCollections.productDoc(_tenantId, product.id), data);
  }

  Future<void> deleteProduct(String id) {
    return _client.deleteDocument(FirestoreCollections.productDoc(_tenantId, id));
  }

  /// Restock: adds [qty] as a lot expiring on [expiry] (merged into an
  /// existing lot with the same date). The same product / barcode can hold
  /// lots with different expiry dates.
  Future<void> addStock(ProductModel product, double qty, {DateTime? expiry, AlsoWrite? also}) {
    if (qty <= 0) return Future.value();
    final lots = [...product.stockBatches];
    final i = lots.indexWhere((b) => b.sameExpiryAs(expiry));
    if (i >= 0) {
      lots[i] = lots[i].copyWith(qty: lots[i].qty + qty);
    } else {
      lots.add(StockBatch(id: StockBatch.newId(), qty: qty, expiryDate: expiry, receivedAt: DateTime.now()));
    }
    return _writeLots(product.id, lots, qty, also: also);
  }

  /// Removes [qty] (count correction) first-expiry-first-out. Damaged,
  /// expired or lost stock goes through `StockLossesRepository.record`
  /// so it is recorded.
  Future<void> removeStock(ProductModel product, double qty) {
    if (qty <= 0) return Future.value();
    final take = qty > product.stock ? product.stock : qty;
    return _writeLots(product.id, product.takeStock(take).remaining, -take);
  }

  /// Removes one lot entirely.
  Future<void> removeLot(ProductModel product, String lotId) {
    final lots = product.stockBatches;
    final lot = lots.where((b) => b.id == lotId).firstOrNull;
    if (lot == null) return Future.value();
    return _writeLots(product.id, [for (final b in lots) if (b.id != lotId) b], -lot.qty);
  }

  /// Lot list replaced, total moved with an atomic increment so sales made
  /// meanwhile on another device aren't overwritten.
  Future<void> _writeLots(String id, List<StockBatch> lots, double delta, {AlsoWrite? also}) {
    final path = FirestoreCollections.productDoc(_tenantId, id);
    final data = {
      ...ProductModel.lotFields(lots),
      'stock': _client.increment(delta),
      'updatedAt': toTimestamp(DateTime.now()),
    };
    if (also == null) return _client.updateDocument(path, data);
    return _client.runBatch((batch) {
      batch.update(path, data);
      also(batch, id);
    });
  }

  /// The product that already uses [barcode], if any (from the server or
  /// the offline cache).
  Future<ProductModel?> findByBarcode(String barcode) async {
    final code = barcode.trim();
    if (code.isEmpty) return null;
    final matches = await _client.getCollection(
      FirestoreCollections.products(_tenantId),
      filters: [FirestoreFilter('barcode', FirestoreOp.isEqualTo, code)],
      limit: 1,
    );
    return matches.isEmpty ? null : ProductModel.fromMap(matches.first);
  }

  Future<void> _ensureBarcodeIsFree(String barcode, {String? exceptId}) async {
    final code = barcode.trim();
    if (code.isEmpty) return;
    final matches = await _client.getCollection(
      FirestoreCollections.products(_tenantId),
      filters: [FirestoreFilter('barcode', FirestoreOp.isEqualTo, code)],
      limit: 2,
    );
    if (matches.any((m) => m['id'] != exceptId)) {
      throw const AppFailure(AppStrings.errBarcodeTaken);
    }
  }
}
