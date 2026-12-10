import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../common_models/customer_model.dart';
import '../../../common_models/sale_model.dart';

final customersRepositoryProvider = Provider<CustomersRepository>((ref) {
  return CustomersRepository(ref.watch(firebaseClientProvider), ref.watch(currentTenantIdProvider) ?? '');
});

final customersStreamProvider = StreamProvider<List<CustomerModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(customersRepositoryProvider).watchCustomers();
});

final customerProvider = StreamProvider.autoDispose.family<CustomerModel?, String>((ref, id) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(customersRepositoryProvider).watchCustomer(id);
});

final customerSalesProvider = StreamProvider.autoDispose.family<List<SaleModel>, String>((ref, id) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(customersRepositoryProvider).watchCustomerSales(id);
});

class CustomersRepository {
  final FirebaseClient _client;
  final String _tenantId;
  CustomersRepository(this._client, this._tenantId);

  Stream<List<CustomerModel>> watchCustomers() {
    return _client
        .streamCollection(FirestoreCollections.customers(_tenantId), orderBy: 'nameLower')
        .map((docs) => docs.map(CustomerModel.fromMap).toList());
  }

  Stream<CustomerModel?> watchCustomer(String id) {
    return _client
        .streamDocument(FirestoreCollections.customerDoc(_tenantId, id))
        .map((doc) => doc == null ? null : CustomerModel.fromMap(doc));
  }

  /// Purchase history. Sorted on the device so no composite index is needed.
  Stream<List<SaleModel>> watchCustomerSales(String customerId) {
    return _client
        .streamCollection(
          FirestoreCollections.sales(_tenantId),
          filters: [FirestoreFilter('customerId', FirestoreOp.isEqualTo, customerId)],
        )
        .map((docs) => docs.map(SaleModel.fromMap).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  Future<CustomerModel> addCustomer(CustomerModel customer) async {
    final id = await _client.addDocument(FirestoreCollections.customers(_tenantId), customer.toNewMap());
    return customer.copyWith(id: id);
  }

  Future<void> updateCustomer(CustomerModel customer) {
    return _client.updateDocument(FirestoreCollections.customerDoc(_tenantId, customer.id), customer.toProfileMap());
  }

  /// Deletes the profile only; past invoices keep the customer's name.
  Future<void> deleteCustomer(String id) {
    return _client.deleteDocument(FirestoreCollections.customerDoc(_tenantId, id));
  }
}
