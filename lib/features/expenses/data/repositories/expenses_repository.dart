import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/map_parsers.dart';
import '../../../common_models/expense_model.dart';

final expensesRepositoryProvider = Provider<ExpensesRepository>((ref) {
  return ExpensesRepository(ref.watch(firebaseClientProvider), ref.watch(currentTenantIdProvider) ?? '');
});

class ExpensesRepository {
  final FirebaseClient _client;
  final String _tenantId;
  ExpensesRepository(this._client, this._tenantId);

  /// Expenses dated in `[start, end)`, newest first.
  Stream<List<ExpenseModel>> watchExpensesBetween(DateTime start, DateTime end) {
    return _client
        .streamCollection(
          FirestoreCollections.expenses(_tenantId),
          filters: [
            FirestoreFilter('date', FirestoreOp.isGreaterThanOrEqualTo, toTimestamp(start)),
            FirestoreFilter('date', FirestoreOp.isLessThan, toTimestamp(end)),
          ],
          orderBy: 'date',
          descending: true,
        )
        .map((docs) => docs.map(ExpenseModel.fromMap).toList());
  }

  Future<void> addExpense(ExpenseModel expense) {
    return _client.addDocument(FirestoreCollections.expenses(_tenantId), expense.toMap());
  }

  Future<void> updateExpense(ExpenseModel expense) {
    final data = expense.toMap()..remove('createdAt');
    return _client.updateDocument(FirestoreCollections.expenseDoc(_tenantId, expense.id), data);
  }

  Future<void> deleteExpense(String id) {
    return _client.deleteDocument(FirestoreCollections.expenseDoc(_tenantId, id));
  }
}
