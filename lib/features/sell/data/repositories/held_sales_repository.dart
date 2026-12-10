import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../common_models/held_sale_model.dart';

final heldSalesRepositoryProvider = Provider<HeldSalesRepository>((ref) {
  return HeldSalesRepository(ref.watch(firebaseClientProvider), ref.watch(currentTenantIdProvider) ?? '');
});

/// Carts on hold, oldest first (served first). Shared by every phone of
/// the shop.
final heldSalesStreamProvider = StreamProvider<List<HeldSaleModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(heldSalesRepositoryProvider).watchHeldSales();
});

class HeldSalesRepository {
  final FirebaseClient _client;
  final String _tenantId;
  HeldSalesRepository(this._client, this._tenantId);

  Stream<List<HeldSaleModel>> watchHeldSales() {
    return _client
        .streamCollection(FirestoreCollections.heldSales(_tenantId), orderBy: 'createdAt')
        .map((docs) => docs.map(HeldSaleModel.fromMap).toList());
  }

  /// Parks a cart. Works offline. Nothing else (stock, customer) changes.
  Future<String> hold(HeldSaleModel sale) {
    return _client.addDocument(FirestoreCollections.heldSales(_tenantId), sale.toMap());
  }

  /// Removes a held cart — after it was resumed, or when discarded.
  Future<void> remove(String id) {
    return _client.deleteDocument(FirestoreCollections.heldSaleDoc(_tenantId, id));
  }
}
