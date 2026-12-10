import '../../core/constants/app_strings.dart';
import '../../core/constants/payment_method.dart';
import '../../core/utils/map_parsers.dart';
import 'stock_batch.dart';

class SaleItem {
  final String productId; // empty for a custom (non-catalog) item
  final String name;
  final double price;
  final double cost;
  final double qty;
  final String unit;

  /// Which stock lots this line was taken from (empty for untracked or
  /// custom items, and for sales made before lots existed).
  final List<BatchAllocation> batches;

  const SaleItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.cost,
    required this.qty,
    required this.unit,
    this.batches = const [],
  });

  /// Expiry dates of the lots sold, soonest first (for the receipt).
  List<DateTime> get expiryDates {
    final dates = <DateTime>[for (final b in batches) if (b.expiryDate != null) b.expiryDate!]..sort();
    return dates;
  }

  SaleItem withBatches(List<BatchAllocation> batches) =>
      SaleItem(productId: productId, name: name, price: price, cost: cost, qty: qty, unit: unit, batches: batches);

  double get total => price * qty;
  double get profit => (price - cost) * qty;
  bool get isCustom => productId.isEmpty;

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    final raw = map['batches'];
    return SaleItem(
      productId: parseString(map['productId']),
      name: parseString(map['name']),
      price: parseDouble(map['price']),
      cost: parseDouble(map['cost']),
      qty: parseDouble(map['qty'], fallback: 1),
      unit: parseString(map['unit'], fallback: 'pcs'),
      batches: raw is List
          ? raw.whereType<Map>().map((m) => BatchAllocation.fromMap(Map<String, dynamic>.from(m))).toList()
          : const [],
    );
  }

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'name': name,
        'price': price,
        'cost': cost,
        'qty': qty,
        'unit': unit,
        if (batches.isNotEmpty) 'batches': batches.map((b) => b.toMap()).toList(),
      };
}

/// One payment taken at checkout. A sale paid with one method has one
/// tender; a split payment ("300 cash + 200 bKash") has several. Only
/// cash may be more than the bill — [amount] is what was handed over, so
/// the sale's `change` comes out of the cash tenders.
class SaleTender {
  final String methodId; // tenants/{tid}/payment_methods/{id}
  final String name; // the method's name at the time of the sale
  final PaymentMethod type;
  final double amount;

  const SaleTender({required this.methodId, required this.name, required this.type, required this.amount});

  factory SaleTender.fromMap(Map<String, dynamic> map) {
    final type = PaymentMethod.fromKey(map['type'] as String?);
    return SaleTender(
      methodId: parseString(map['methodId'], fallback: type.key),
      name: parseString(map['name'], fallback: type.label),
      type: type,
      amount: parseDouble(map['amount']),
    );
  }

  Map<String, dynamic> toMap() => {'methodId': methodId, 'name': name, 'type': type.key, 'amount': amount};
}

/// Money a sale brought in, by payment method name — what the reports
/// add up. The unpaid part is a [PaymentMethod.credit] share.
typedef PaymentShare = ({String name, PaymentMethod type, double amount});

/// One completed sale — the invoice.
class SaleModel {
  final String id;
  final String invoiceNo;
  final List<SaleItem> items;
  final double subtotal;
  final double discount;
  final double vat;
  final double vatRate; // percent, 0 when VAT is off
  final double total;
  final double paid;
  final double due;
  final double change;

  /// The main payment kind (the largest tender; [PaymentMethod.credit] when
  /// part of the bill is unpaid). Kept for older app versions and the
  /// admin site — [tenders] has the full picture.
  final PaymentMethod paymentMethod;

  /// Payments taken at checkout. Empty for sales made before split
  /// payments existed, and for due sales with no advance.
  final List<SaleTender> tenders;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final String employeeId;
  final String employeeName;
  final String note;
  final DateTime createdAt;

  const SaleModel({
    required this.id,
    required this.invoiceNo,
    required this.items,
    required this.subtotal,
    required this.discount,
    this.vat = 0,
    this.vatRate = 0,
    required this.total,
    required this.paid,
    required this.due,
    required this.change,
    required this.paymentMethod,
    this.tenders = const [],
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    this.customerEmail = '',
    required this.employeeId,
    required this.employeeName,
    required this.note,
    required this.createdAt,
  });

  bool get hasDue => due > 0.009;
  bool get hasVat => vat > 0.009;

  /// Cash actually handed over (paid is capped at the total; change is
  /// the rest).
  double get tendered => paid + change;
  bool get hasCustomer => customerId.isNotEmpty;
  double get itemCount => items.fold<double>(0, (s, i) => s + i.qty);
  double get profit => items.fold<double>(0, (s, i) => s + i.profit) - discount;

  bool get isSplitPayment => tenders.length > 1;

  /// Payment rows for receipts: the tenders, or — for older sales — one
  /// row with [paymentMethod] and the amount handed over.
  List<SaleTender> get paymentLines => tenders.isNotEmpty
      ? tenders
      : [SaleTender(methodId: paymentMethod.key, name: paymentMethod.label, type: paymentMethod, amount: tendered)];

  /// "Cash", or "Cash + bKash" for a split payment.
  String get paymentLabel => tenders.isEmpty ? paymentMethod.label : tenders.map((t) => t.name).join(' + ');

  /// The sale's total split by how it was paid (change taken off the cash,
  /// the unpaid rest as due). Always adds up to [total].
  List<PaymentShare> get paymentShares {
    final out = <PaymentShare>[];
    if (tenders.isEmpty) {
      // Older sales: a due sale counted fully as due, like before.
      if (paymentMethod == PaymentMethod.credit) return [(name: paymentMethod.label, type: paymentMethod, amount: total)];
      if (paid > 0) out.add((name: paymentMethod.label, type: paymentMethod, amount: paid));
    } else {
      var changeLeft = change;
      for (final t in tenders) {
        var amount = t.amount;
        if (t.type == PaymentMethod.cash && changeLeft > 0) {
          final back = changeLeft < amount ? changeLeft : amount;
          amount -= back;
          changeLeft -= back;
        }
        if (amount > 0.0001) out.add((name: t.name, type: t.type, amount: amount));
      }
    }
    if (hasDue) out.add((name: AppStrings.due, type: PaymentMethod.credit, amount: due));
    return out;
  }

  factory SaleModel.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    final rawTenders = map['tenders'];
    return SaleModel(
      id: parseString(map['id']),
      invoiceNo: parseString(map['invoiceNo']),
      items: rawItems is List
          ? rawItems.whereType<Map>().map((m) => SaleItem.fromMap(Map<String, dynamic>.from(m))).toList()
          : const [],
      subtotal: parseDouble(map['subtotal']),
      discount: parseDouble(map['discount']),
      vat: parseDouble(map['vat']),
      vatRate: parseDouble(map['vatRate']),
      total: parseDouble(map['total']),
      paid: parseDouble(map['paid']),
      due: parseDouble(map['due']),
      change: parseDouble(map['change']),
      paymentMethod: PaymentMethod.fromKey(map['paymentMethod'] as String?),
      tenders: rawTenders is List
          ? rawTenders.whereType<Map>().map((m) => SaleTender.fromMap(Map<String, dynamic>.from(m))).toList()
          : const [],
      customerId: parseString(map['customerId']),
      customerName: parseString(map['customerName']),
      customerPhone: parseString(map['customerPhone']),
      customerEmail: parseString(map['customerEmail']),
      employeeId: parseString(map['employeeId']),
      employeeName: parseString(map['employeeName']),
      note: parseString(map['note']),
      createdAt: parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'invoiceNo': invoiceNo,
        'items': items.map((i) => i.toMap()).toList(),
        'productIds': items.where((i) => !i.isCustom).map((i) => i.productId).toSet().toList(),
        'subtotal': subtotal,
        'discount': discount,
        'vat': vat,
        'vatRate': vatRate,
        'total': total,
        'paid': paid,
        'due': due,
        'change': change,
        'paymentMethod': paymentMethod.key,
        if (tenders.isNotEmpty) 'tenders': tenders.map((t) => t.toMap()).toList(),
        'customerId': customerId,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'customerEmail': customerEmail,
        'employeeId': employeeId,
        'employeeName': employeeName,
        'note': note,
        'createdAt': toTimestamp(createdAt),
      };

  SaleModel copyWith({String? id, double? paid, double? due, List<SaleItem>? items}) {
    return SaleModel(
      id: id ?? this.id,
      invoiceNo: invoiceNo,
      items: items ?? this.items,
      subtotal: subtotal,
      discount: discount,
      vat: vat,
      vatRate: vatRate,
      total: total,
      paid: paid ?? this.paid,
      due: due ?? this.due,
      change: change,
      paymentMethod: paymentMethod,
      tenders: tenders,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      customerEmail: customerEmail,
      employeeId: employeeId,
      employeeName: employeeName,
      note: note,
      createdAt: createdAt,
    );
  }
}
