import '../../core/constants/catalog.dart';
import '../../core/utils/map_parsers.dart';

/// What a signed-in person may do in their shop. Stored lowercase in
/// `users/{uid}.role` so the security rules can check it.
enum AppRole {
  owner('owner'),
  manager('manager'),
  cashier('cashier'),
  staff('staff');

  final String key;
  const AppRole(this.key);

  static AppRole fromKey(String? key) =>
      AppRole.values.firstWhere((r) => r.key == key, orElse: () => AppRole.staff);

  /// Maps the employee form's role label ("Cashier", "Salesperson"…) to a
  /// permission level. Anything that isn't Owner / Manager / Cashier gets
  /// staff permissions.
  static AppRole fromLabel(String label) {
    if (label == Catalog.ownerRole) return AppRole.owner;
    if (label == Catalog.managerRole) return AppRole.manager;
    final l = label.toLowerCase();
    if (l == AppRole.cashier.key || l == 'pharmacist') return AppRole.cashier;
    return AppRole.staff;
  }

  bool get isOwner => this == AppRole.owner;

  /// Owner and Manager run the shop: products, expenses, reports, voids.
  bool get canManageShop => this == AppRole.owner || this == AppRole.manager;

  /// Only the owner handles staff, shop settings and the subscription.
  bool get canManageStaff => isOwner;
  bool get canManageSubscription => isOwner;
}

/// `users/{uid}` — links a Firebase Auth account to its shop and role.
class AppUserModel {
  final String uid;
  final String tenantId;
  final AppRole role;
  final String name;
  final String email;
  final String phone;
  final bool active;
  final DateTime? lastSeenAt;

  const AppUserModel({
    required this.uid,
    required this.tenantId,
    required this.role,
    this.name = '',
    this.email = '',
    this.phone = '',
    this.active = true,
    this.lastSeenAt,
  });

  factory AppUserModel.fromMap(Map<String, dynamic> map) => AppUserModel(
        uid: parseString(map['id']),
        tenantId: parseString(map['tenantId']),
        role: AppRole.fromKey(map['role'] as String?),
        name: parseString(map['name']),
        email: parseString(map['email']),
        phone: parseString(map['phone']),
        active: parseBool(map['active'], fallback: true),
        lastSeenAt: parseDateOrNull(map['lastSeenAt']),
      );

  Map<String, dynamic> toNewMap() => {
        'tenantId': tenantId,
        'role': role.key,
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone.trim(),
        'active': active,
      };
}
