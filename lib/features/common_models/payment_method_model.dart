import '../../core/constants/payment_method.dart';
import '../../core/utils/map_parsers.dart';

/// One way the shop takes money — "Cash", "bKash", "City Bank card" —
/// set up by the owner in `tenants/{tid}/payment_methods/{id}`.
///
/// Until the owner changes anything the collection is empty and the app
/// uses [defaults]; the first change writes the defaults too (same ids),
/// so the list never jumps.
class PaymentMethodModel {
  final String id;
  final String name;
  final PaymentMethod type; // never credit
  final String details; // account / wallet number, shown to the cashier
  final bool active;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  const PaymentMethodModel({
    required this.id,
    required this.name,
    required this.type,
    this.details = '',
    this.active = true,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isCash => type == PaymentMethod.cash;

  /// What a shop starts with — ids equal the kind keys, matching the
  /// `paymentMethod` stored on sales made before methods were editable.
  static final List<PaymentMethodModel> defaults = [
    for (final (i, t) in [PaymentMethod.cash, PaymentMethod.card, PaymentMethod.mobileBanking].indexed)
      PaymentMethodModel(
        id: t.key,
        name: t.label,
        type: t,
        sortOrder: i,
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      ),
  ];

  /// Display order: [sortOrder], then name.
  static int compare(PaymentMethodModel a, PaymentMethodModel b) {
    final c = a.sortOrder.compareTo(b.sortOrder);
    return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  factory PaymentMethodModel.fromMap(Map<String, dynamic> map) {
    final type = PaymentMethod.fromKey(map['type'] as String?);
    return PaymentMethodModel(
      id: parseString(map['id']),
      name: parseString(map['name'], fallback: type.label),
      type: type == PaymentMethod.credit ? PaymentMethod.other : type,
      details: parseString(map['details']),
      active: parseBool(map['active'], fallback: true),
      sortOrder: parseInt(map['sortOrder']),
      createdAt: parseDate(map['createdAt']),
      updatedAt: parseDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name.trim(),
    'type': type.key,
    'details': details.trim(),
    'active': active,
    'sortOrder': sortOrder,
    'createdAt': toTimestamp(createdAt),
    'updatedAt': toTimestamp(updatedAt),
  };

  PaymentMethodModel copyWith({
    String? id,
    String? name,
    PaymentMethod? type,
    String? details,
    bool? active,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PaymentMethodModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      details: details ?? this.details,
      active: active ?? this.active,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
