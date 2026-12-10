import '../../core/utils/map_parsers.dart';

/// Someone the shop buys stock from.
///
/// [balance] is what the shop owes this supplier: positive = due
/// (payable), negative = advance (paid ahead, used up by later
/// purchases). Totals are moved with atomic increments by
/// `SuppliersRepository`, so editing the profile never overwrites them.
class SupplierModel {
  final String id;
  final String name;
  final String company;
  final String phone;
  final String address;
  final String note;
  final double balance;
  final double totalPurchased;
  final double totalPaid;
  final DateTime? lastTransactionAt;
  final DateTime createdAt;

  const SupplierModel({
    required this.id,
    required this.name,
    this.company = '',
    this.phone = '',
    this.address = '',
    this.note = '',
    this.balance = 0,
    this.totalPurchased = 0,
    this.totalPaid = 0,
    this.lastTransactionAt,
    required this.createdAt,
  });

  static const double _epsilon = 0.009;

  /// What the shop still has to pay.
  double get due => balance > _epsilon ? balance : 0;

  /// Paid ahead, not yet used by purchases.
  double get advance => balance < -_epsilon ? -balance : 0;

  bool get hasDue => due > 0;
  bool get hasAdvance => advance > 0;

  /// "Company · phone" — whichever are set.
  String get subtitle => [company, phone].where((v) => v.trim().isNotEmpty).join(' · ');

  factory SupplierModel.fromMap(Map<String, dynamic> map) {
    return SupplierModel(
      id: parseString(map['id']),
      name: parseString(map['name']),
      company: parseString(map['company']),
      phone: parseString(map['phone']),
      address: parseString(map['address']),
      note: parseString(map['note']),
      balance: parseDouble(map['balance']),
      totalPurchased: parseDouble(map['totalPurchased']),
      totalPaid: parseDouble(map['totalPaid']),
      lastTransactionAt: parseDateOrNull(map['lastTransactionAt']),
      createdAt: parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toProfileMap() => {
        'name': name.trim(),
        'nameLower': name.trim().toLowerCase(),
        'company': company.trim(),
        'phone': phone.trim(),
        'address': address.trim(),
        'note': note.trim(),
      };

  Map<String, dynamic> toNewMap() => {
        ...toProfileMap(),
        'balance': 0,
        'totalPurchased': 0,
        'totalPaid': 0,
        'lastTransactionAt': null,
        'createdAt': toTimestamp(createdAt),
      };

  SupplierModel copyWith({
    String? id,
    String? name,
    String? company,
    String? phone,
    String? address,
    String? note,
  }) {
    return SupplierModel(
      id: id ?? this.id,
      name: name ?? this.name,
      company: company ?? this.company,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      note: note ?? this.note,
      balance: balance,
      totalPurchased: totalPurchased,
      totalPaid: totalPaid,
      lastTransactionAt: lastTransactionAt,
      createdAt: createdAt,
    );
  }
}
