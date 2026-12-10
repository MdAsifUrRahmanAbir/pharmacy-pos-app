import '../../core/utils/map_parsers.dart';

/// One cart line as parked on a held sale.
class HeldLine {
  final String productId; // empty for a custom item
  final String name;
  final String category;
  final String unit;
  final double price;
  final double cost;
  final double qty;

  const HeldLine({
    required this.productId,
    required this.name,
    required this.category,
    required this.unit,
    required this.price,
    required this.cost,
    required this.qty,
  });

  bool get isCustom => productId.isEmpty;
  double get total => price * qty;

  factory HeldLine.fromMap(Map<String, dynamic> map) => HeldLine(
    productId: parseString(map['productId']),
    name: parseString(map['name']),
    category: parseString(map['category']),
    unit: parseString(map['unit'], fallback: 'pcs'),
    price: parseDouble(map['price']),
    cost: parseDouble(map['cost']),
    qty: parseDouble(map['qty'], fallback: 1),
  );

  Map<String, dynamic> toMap() => {
    'productId': productId,
    'name': name,
    'category': category,
    'unit': unit,
    'price': price,
    'cost': cost,
    'qty': qty,
  };
}

/// One checkout payment row as parked on a held sale. [amount] null =
/// automatic (the last row pays the rest of the bill).
class HeldTender {
  final String methodId;
  final String name; // for display; the method is looked up by id on resume
  final double? amount;

  const HeldTender({required this.methodId, required this.name, this.amount});

  factory HeldTender.fromMap(Map<String, dynamic> map) => HeldTender(
    methodId: parseString(map['methodId']),
    name: parseString(map['name']),
    amount: map['amount'] is num ? (map['amount'] as num).toDouble() : null,
  );

  Map<String, dynamic> toMap() => {'methodId': methodId, 'name': name, 'amount': amount};
}

/// A cart put on hold ("Table 3", "Rahim — back in 10 min") so the
/// counter can serve the next customer. Stock is NOT reserved: it is
/// checked again when the sale is resumed.
///
/// Stored in `tenants/{tid}/held_sales/{id}`, so any phone of the shop can
/// resume it; resuming deletes the doc.
class HeldSaleModel {
  final String id;
  final String label;
  final List<HeldLine> lines;
  final double discountValue;
  final bool discountPercent;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String employeeId;
  final String employeeName;
  final String note;

  /// The payment as entered before holding: method(s), split amounts and
  /// "Due". Empty on sales held before this was saved.
  final List<HeldTender> tenders;
  final bool payLater;

  /// Cart total when held — for the list only; prices are re-checked on
  /// resume.
  final double total;
  final String heldById;
  final String heldByName;
  final DateTime createdAt;

  const HeldSaleModel({
    required this.id,
    required this.label,
    required this.lines,
    this.discountValue = 0,
    this.discountPercent = false,
    this.customerId = '',
    this.customerName = '',
    this.customerPhone = '',
    this.employeeId = '',
    this.employeeName = '',
    this.note = '',
    this.tenders = const [],
    this.payLater = false,
    required this.total,
    this.heldById = '',
    this.heldByName = '',
    required this.createdAt,
  });

  double get itemCount => lines.fold<double>(0, (s, l) => s + l.qty);
  bool get hasCustomer => customerId.isNotEmpty;

  /// The label, else the customer, else the first items.
  String get title {
    if (label.trim().isNotEmpty) return label.trim();
    if (customerName.isNotEmpty) return customerName;
    return lines.take(2).map((l) => l.name).join(', ');
  }

  factory HeldSaleModel.fromMap(Map<String, dynamic> map) {
    final raw = map['lines'];
    final rawTenders = map['tenders'];
    return HeldSaleModel(
      id: parseString(map['id']),
      label: parseString(map['label']),
      lines: raw is List
          ? raw.whereType<Map>().map((m) => HeldLine.fromMap(Map<String, dynamic>.from(m))).toList()
          : const [],
      discountValue: parseDouble(map['discountValue']),
      discountPercent: parseString(map['discountType']) == 'percent',
      customerId: parseString(map['customerId']),
      customerName: parseString(map['customerName']),
      customerPhone: parseString(map['customerPhone']),
      employeeId: parseString(map['employeeId']),
      employeeName: parseString(map['employeeName']),
      note: parseString(map['note']),
      tenders: rawTenders is List
          ? rawTenders.whereType<Map>().map((m) => HeldTender.fromMap(Map<String, dynamic>.from(m))).toList()
          : const [],
      payLater: parseBool(map['payLater']),
      total: parseDouble(map['total']),
      heldById: parseString(map['heldById']),
      heldByName: parseString(map['heldByName']),
      createdAt: parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'label': label.trim(),
    'lines': lines.map((l) => l.toMap()).toList(),
    'discountValue': discountValue,
    'discountType': discountPercent ? 'percent' : 'flat',
    'customerId': customerId,
    'customerName': customerName,
    'customerPhone': customerPhone,
    'employeeId': employeeId,
    'employeeName': employeeName,
    'note': note.trim(),
    'tenders': tenders.map((t) => t.toMap()).toList(),
    'payLater': payLater,
    'total': total,
    'heldById': heldById,
    'heldByName': heldByName,
    'createdAt': toTimestamp(createdAt),
  };
}
