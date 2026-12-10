import '../../core/utils/map_parsers.dart';

class CustomerModel {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String address;
  final String note;
  final double totalSpent;
  final double totalDue;
  final int visits;
  final DateTime? lastPurchaseAt;
  final DateTime createdAt;

  const CustomerModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email = '',
    this.address = '',
    this.note = '',
    this.totalSpent = 0,
    this.totalDue = 0,
    this.visits = 0,
    this.lastPurchaseAt,
    required this.createdAt,
  });

  bool get hasDue => totalDue > 0.009;

  factory CustomerModel.fromMap(Map<String, dynamic> map) {
    return CustomerModel(
      id: parseString(map['id']),
      name: parseString(map['name']),
      phone: parseString(map['phone']),
      email: parseString(map['email']),
      address: parseString(map['address']),
      note: parseString(map['note']),
      totalSpent: parseDouble(map['totalSpent']),
      totalDue: parseDouble(map['totalDue']),
      visits: parseInt(map['visits']),
      lastPurchaseAt: parseDateOrNull(map['lastPurchaseAt']),
      createdAt: parseDate(map['createdAt']),
    );
  }

  /// Profile fields only — totals are maintained with atomic increments
  /// by sales, so editing a customer never overwrites them.
  Map<String, dynamic> toProfileMap() => {
        'name': name.trim(),
        'nameLower': name.trim().toLowerCase(),
        'phone': phone.trim(),
        'email': email.trim(),
        'address': address.trim(),
        'note': note.trim(),
      };

  Map<String, dynamic> toNewMap() => {
        ...toProfileMap(),
        'totalSpent': 0,
        'totalDue': 0,
        'visits': 0,
        'lastPurchaseAt': null,
        'createdAt': toTimestamp(createdAt),
      };

  CustomerModel copyWith({String? id, String? name, String? phone, String? email, String? address, String? note}) {
    return CustomerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      note: note ?? this.note,
      totalSpent: totalSpent,
      totalDue: totalDue,
      visits: visits,
      lastPurchaseAt: lastPurchaseAt,
      createdAt: createdAt,
    );
  }
}
