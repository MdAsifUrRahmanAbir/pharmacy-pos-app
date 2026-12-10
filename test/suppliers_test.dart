import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/features/common_models/supplier_model.dart';
import 'package:pharmacy_pos/features/common_models/supplier_transaction_model.dart';

SupplierTransactionModel _entry(SupplierTxnType type, double amount, {double? paid}) => SupplierTransactionModel(
      id: 't',
      supplierId: 's',
      type: type,
      amount: amount,
      paid: paid ?? amount,
      createdAt: DateTime(2026),
    );

void main() {
  group('supplier balance', () {
    test('positive balance is due, negative is advance', () {
      final owes = SupplierModel(id: 's', name: 'A', balance: 500, createdAt: DateTime(2026));
      expect(owes.due, 500);
      expect(owes.advance, 0);
      final ahead = SupplierModel(id: 's', name: 'A', balance: -200, createdAt: DateTime(2026));
      expect(ahead.due, 0);
      expect(ahead.advance, 200);
      final settled = SupplierModel(id: 's', name: 'A', createdAt: DateTime(2026));
      expect(settled.hasDue || settled.hasAdvance, isFalse);
    });

    test('purchase adds the unpaid part; payments and advances reduce', () {
      final purchase = _entry(SupplierTxnType.purchase, 1000, paid: 400);
      expect(purchase.balanceDelta, 600);
      expect(purchase.cashOut, 400);
      expect(_entry(SupplierTxnType.payment, 300).balanceDelta, -300);
      expect(_entry(SupplierTxnType.advance, 250).balanceDelta, -250);
      expect(_entry(SupplierTxnType.advance, 250).cashOut, 250);
    });

    test('ledger round-trips through a map', () {
      final t = _entry(SupplierTxnType.purchase, 800, paid: 100);
      final back = SupplierTransactionModel.fromMap({...t.toMap(), 'id': 't'});
      expect(back.type, SupplierTxnType.purchase);
      expect(back.balanceDelta, 700);
    });
  });
}
