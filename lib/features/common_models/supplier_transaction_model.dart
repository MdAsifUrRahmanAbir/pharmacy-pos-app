import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/utils/map_parsers.dart';
import 'payment_method_model.dart';
import 'supplier_model.dart';

/// One line of a supplier's ledger.
///  * [purchase] — goods / a bill: [SupplierTransactionModel.amount] is the
///    bill, `paid` what was paid on the spot; the rest becomes due (or is
///    taken from the advance).
///  * [payment] — paying off due.
///  * [advance] — paying ahead of the next delivery.
enum SupplierTxnType {
  purchase('purchase', AppStrings.supplierPurchase, Icons.inventory_2_outlined),
  payment('payment', AppStrings.supplierPayment, Icons.payments_outlined),
  advance('advance', AppStrings.supplierAdvance, Icons.savings_outlined);

  final String key;
  final String label;
  final IconData icon;
  const SupplierTxnType(this.key, this.label, this.icon);

  static SupplierTxnType fromKey(String? key) =>
      values.firstWhere((t) => t.key == key, orElse: () => SupplierTxnType.payment);
}

class SupplierTransactionModel {
  final String id;
  final String supplierId;
  final SupplierTxnType type;
  final double amount;
  final double paid;
  final String methodId;
  final String methodName;
  final String note;

  /// Set when the purchase came from adding a product or stock.
  final String productId;
  final String productName;
  final double qty;
  final String unit;
  final DateTime createdAt;

  const SupplierTransactionModel({
    required this.id,
    required this.supplierId,
    required this.type,
    required this.amount,
    required this.paid,
    this.methodId = '',
    this.methodName = '',
    this.note = '',
    this.productId = '',
    this.productName = '',
    this.qty = 0,
    this.unit = '',
    required this.createdAt,
  });

  /// Change in what the shop owes the supplier.
  double get balanceDelta => type == SupplierTxnType.purchase ? amount - paid : -amount;

  /// Money that left the shop.
  double get cashOut => type == SupplierTxnType.purchase ? paid : amount;

  factory SupplierTransactionModel.fromMap(Map<String, dynamic> map) {
    return SupplierTransactionModel(
      id: parseString(map['id']),
      supplierId: parseString(map['supplierId']),
      type: SupplierTxnType.fromKey(map['type'] as String?),
      amount: parseDouble(map['amount']),
      paid: parseDouble(map['paid']),
      methodId: parseString(map['methodId']),
      methodName: parseString(map['methodName']),
      note: parseString(map['note']),
      productId: parseString(map['productId']),
      productName: parseString(map['productName']),
      qty: parseDouble(map['qty']),
      unit: parseString(map['unit']),
      createdAt: parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'supplierId': supplierId,
        'type': type.key,
        'amount': amount,
        'paid': paid,
        'methodId': methodId,
        'methodName': methodName,
        'note': note.trim(),
        'productId': productId,
        'productName': productName,
        'qty': qty,
        'unit': unit,
        'createdAt': toTimestamp(createdAt),
      };
}

/// A purchase entered while adding a product or stock: who it was bought
/// from, the bill and what was paid now.
class SupplierPurchase {
  final SupplierModel supplier;
  final double amount;
  final double paid;
  final PaymentMethodModel? method;
  final String note;

  const SupplierPurchase({
    required this.supplier,
    required this.amount,
    required this.paid,
    this.method,
    this.note = '',
  });

  /// Nothing to record — only the supplier is linked.
  bool get isEmpty => amount <= 0.0001 && paid <= 0.0001;
}
