import '../../core/utils/map_parsers.dart';
import 'subscription_models.dart';

/// A shop (`tenants/{tenantId}`). The id is the owner's Firebase Auth uid.
class TenantModel {
  final String id;
  final String shopName;
  final String ownerName;
  final String phone; // E.164, e.g. +8801712345678
  final String email;
  final String address;
  final String businessType;
  final String country; // ISO-2: "BD", "US"…
  final String currency; // "BDT" | "USD"
  final int employeeCount; // staff added by the owner (the owner isn't counted)
  final ShopSubscriptionModel subscription;
  final DateTime? createdAt;

  const TenantModel({
    required this.id,
    this.shopName = '',
    this.ownerName = '',
    this.phone = '',
    this.email = '',
    this.address = '',
    this.businessType = '',
    this.country = PlanCurrency.bangladesh,
    this.currency = PlanCurrency.bdt,
    this.employeeCount = 0,
    this.subscription = const ShopSubscriptionModel(),
    this.createdAt,
  });

  bool get isBangladesh => PlanCurrency.isBangladesh(country);

  factory TenantModel.fromMap(Map<String, dynamic> map) {
    final sub = map['subscription'];
    return TenantModel(
      id: parseString(map['id']),
      shopName: parseString(map['shopName']),
      ownerName: parseString(map['ownerName']),
      phone: parseString(map['phone']),
      email: parseString(map['email']),
      address: parseString(map['address']),
      businessType: parseString(map['businessType']),
      country: parseString(map['country'], fallback: PlanCurrency.bangladesh),
      currency: parseString(map['currency'], fallback: PlanCurrency.bdt),
      employeeCount: parseInt(map['employeeCount']),
      subscription: ShopSubscriptionModel.fromMap(sub is Map ? Map<String, dynamic>.from(sub) : null),
      createdAt: parseDateOrNull(map['createdAt']),
    );
  }

  /// Fields the owner may edit (everything except the subscription and
  /// the employee counter).
  Map<String, dynamic> toProfileMap() => {
        'shopName': shopName.trim(),
        'ownerName': ownerName.trim(),
        'phone': phone.trim(),
        'email': email.trim().toLowerCase(),
        'address': address.trim(),
        'businessType': businessType,
        'country': country,
        'currency': currency,
      };
}
