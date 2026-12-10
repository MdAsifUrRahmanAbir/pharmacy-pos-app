import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../../core/constants/payment_method.dart';
import '../../../common_models/customer_model.dart';
import '../../../common_models/employee_model.dart';
import '../../../common_models/held_sale_model.dart';
import '../../../common_models/payment_method_model.dart';
import '../../../common_models/sale_model.dart';

@immutable
class CartLine {
  /// Product id, or `custom-<n>` for a typed-in item.
  final String key;
  final String productId; // empty for custom items
  final String name;
  final String category;
  final String unit;
  final double price;
  final double cost;
  final double qty;

  /// Available stock for tracked products, null when not tracked.
  final double? maxQty;

  const CartLine({
    required this.key,
    required this.productId,
    required this.name,
    required this.category,
    required this.unit,
    required this.price,
    required this.cost,
    required this.qty,
    this.maxQty,
  });

  bool get isCustom => productId.isEmpty;
  double get total => price * qty;

  CartLine copyWith({double? qty, double? price}) => CartLine(
        key: key,
        productId: productId,
        name: name,
        category: category,
        unit: unit,
        price: price ?? this.price,
        cost: cost,
        qty: qty ?? this.qty,
        maxQty: maxQty,
      );

  SaleItem toSaleItem() =>
      SaleItem(productId: productId, name: name, price: price, cost: cost, qty: qty, unit: unit);

  HeldLine toHeldLine() =>
      HeldLine(productId: productId, name: name, category: category, unit: unit, price: price, cost: cost, qty: qty);
}

enum DiscountType { flat, percent }

/// One payment row at checkout. [amount] null = automatic: the last row
/// covers whatever is left of the bill (see [CartState.tenderAmount]).
@immutable
class CartTender {
  final int key;
  final PaymentMethodModel method;
  final double? amount;

  const CartTender({required this.key, required this.method, this.amount});

  CartTender copyWith({PaymentMethodModel? method, double? amount, bool clearAmount = false}) => CartTender(
        key: key,
        method: method ?? this.method,
        amount: clearAmount ? null : (amount ?? this.amount),
      );
}

@immutable
class CartState {
  final List<CartLine> lines;
  final double discountValue;
  final DiscountType discountType;

  /// How the customer pays: one row normally, several for a split payment
  /// ("300 cash + 200 bKash").
  final List<CartTender> tenders;

  /// "Due" picked: nothing is paid unless an advance is typed, the rest is
  /// due (needs a customer).
  final bool payLater;
  final CustomerModel? customer;
  final EmployeeModel? employee;
  final String note;

  /// Bumps on every add — the cart icon listens to it to bounce.
  final int addTick;

  /// VAT percent from Shop settings (0 = VAT off). Charged on the
  /// subtotal after discount.
  final double vatRate;

  /// Whether Shop settings let staff give discounts.
  final bool discountAllowed;

  const CartState({
    this.lines = const [],
    this.discountValue = 0,
    this.discountType = DiscountType.flat,
    this.tenders = const [],
    this.payLater = false,
    this.customer,
    this.employee,
    this.note = '',
    this.addTick = 0,
    this.vatRate = 0,
    this.discountAllowed = true,
  });

  bool get isEmpty => lines.isEmpty;
  int get lineCount => lines.length;
  double get itemCount => lines.fold<double>(0, (s, l) => s + l.qty);
  double get subtotal => lines.fold<double>(0, (s, l) => s + l.total);

  double get discount {
    final raw = discountType == DiscountType.percent ? subtotal * discountValue / 100 : discountValue;
    return raw.clamp(0, subtotal).toDouble();
  }

  double get taxable => math.max(0.0, subtotal - discount);

  /// Rounded to 2 decimals so the invoice adds up exactly.
  double get vat => vatRate <= 0 ? 0 : (taxable * vatRate / 100 * 100).roundToDouble() / 100;

  double get total => taxable + vat;

  bool get isSplit => tenders.length > 1;

  /// What row [i] pays. A typed amount is used as is; a blank row pays
  /// nothing, except the last row (when not paying later), which covers
  /// the rest of the bill.
  double tenderAmount(int i) {
    final t = tenders[i];
    if (t.amount != null) return t.amount!;
    if (payLater || i != tenders.length - 1) return 0;
    var others = 0.0;
    for (var j = 0; j < tenders.length; j++) {
      if (j != i) others += tenders[j].amount ?? 0;
    }
    return math.max(0.0, total - others);
  }

  /// Everything handed over, change included.
  double get tendered {
    if (tenders.isEmpty) return payLater ? 0 : total;
    var sum = 0.0;
    for (var i = 0; i < tenders.length; i++) {
      sum += tenderAmount(i);
    }
    return sum;
  }

  double get cashTendered {
    var sum = 0.0;
    for (var i = 0; i < tenders.length; i++) {
      if (tenders[i].method.isCash) sum += tenderAmount(i);
    }
    return sum;
  }

  /// What the sale records as paid (never more than the total).
  double get paid => math.min(tendered, total);
  double get due => math.max(0.0, total - tendered);
  double get change => math.max(0.0, tendered - total);

  /// Change can only come back in cash: card / mobile payments may not be
  /// more than what is left of the bill.
  bool get overpaidByNonCash => change > cashTendered + 0.0001;

  /// The kind stored as the sale's `paymentMethod`: due when part of it
  /// is unpaid, else the method that paid the most.
  PaymentMethod get primaryPaymentType {
    if (due > 0.009) return PaymentMethod.credit;
    var best = -1.0;
    var type = PaymentMethod.cash;
    for (var i = 0; i < tenders.length; i++) {
      final a = tenderAmount(i);
      if (a > best) {
        best = a;
        type = tenders[i].method.type;
      }
    }
    return type;
  }

  double qtyOf(String productId) =>
      lines.where((l) => l.productId == productId).fold<double>(0, (s, l) => s + l.qty);

  SaleModel toSaleDraft({required String invoiceNo, required DateTime at}) {
    return SaleModel(
      id: '',
      invoiceNo: invoiceNo,
      items: lines.map((l) => l.toSaleItem()).toList(),
      subtotal: subtotal,
      discount: discount,
      vat: vat,
      vatRate: vat > 0 ? vatRate : 0,
      total: total,
      paid: math.min(paid, total),
      due: due,
      change: change,
      paymentMethod: primaryPaymentType,
      tenders: [
        for (var i = 0; i < tenders.length; i++)
          if (tenderAmount(i) > 0.0001)
            SaleTender(
              methodId: tenders[i].method.id,
              name: tenders[i].method.name,
              type: tenders[i].method.type,
              amount: tenderAmount(i),
            ),
      ],
      customerId: customer?.id ?? '',
      customerName: customer?.name ?? '',
      customerPhone: customer?.phone ?? '',
      customerEmail: customer?.email ?? '',
      employeeId: employee?.id ?? '',
      employeeName: employee?.name ?? '',
      note: note.trim(),
      createdAt: at,
    );
  }

  /// The cart as a held sale (see `HeldSalesRepository`).
  HeldSaleModel toHeld({required String label, required String heldById, required String heldByName, required DateTime at}) {
    return HeldSaleModel(
      id: '',
      label: label,
      lines: lines.map((l) => l.toHeldLine()).toList(),
      discountValue: discountValue,
      discountPercent: discountType == DiscountType.percent,
      customerId: customer?.id ?? '',
      customerName: customer?.name ?? '',
      customerPhone: customer?.phone ?? '',
      employeeId: employee?.id ?? '',
      employeeName: employee?.name ?? '',
      note: note,
      tenders: [
        for (final t in tenders) HeldTender(methodId: t.method.id, name: t.method.name, amount: t.amount),
      ],
      payLater: payLater,
      total: total,
      heldById: heldById,
      heldByName: heldByName,
      createdAt: at,
    );
  }

  /// [clearPaid]: the bill changed, so typed amounts are reset (the last
  /// row goes back to "the rest").
  CartState copyWith({
    List<CartLine>? lines,
    double? discountValue,
    DiscountType? discountType,
    List<CartTender>? tenders,
    bool? payLater,
    bool clearPaid = false,
    CustomerModel? customer,
    bool clearCustomer = false,
    EmployeeModel? employee,
    bool clearEmployee = false,
    String? note,
    int? addTick,
    double? vatRate,
    bool? discountAllowed,
  }) {
    return CartState(
      lines: lines ?? this.lines,
      discountValue: discountValue ?? this.discountValue,
      discountType: discountType ?? this.discountType,
      tenders: clearPaid
          ? [for (final t in tenders ?? this.tenders) t.copyWith(clearAmount: true)]
          : (tenders ?? this.tenders),
      payLater: payLater ?? this.payLater,
      customer: clearCustomer ? null : (customer ?? this.customer),
      employee: clearEmployee ? null : (employee ?? this.employee),
      note: note ?? this.note,
      addTick: addTick ?? this.addTick,
      vatRate: vatRate ?? this.vatRate,
      discountAllowed: discountAllowed ?? this.discountAllowed,
    );
  }
}
