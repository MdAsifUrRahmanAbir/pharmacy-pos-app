import '../../core/constants/catalog.dart';
import '../../core/utils/map_parsers.dart';

/// Employee profile. Password hash fields live in the same Firestore doc
/// but are intentionally NOT part of this model, so they never reach the
/// UI layer. See `EmployeesRepository`.
class EmployeeModel {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String role;
  final String nidNumber; // optional
  final String docImageBase64; // optional NID / document photo (compressed)
  final bool active;
  final DateTime createdAt;

  const EmployeeModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.role,
    this.nidNumber = '',
    this.docImageBase64 = '',
    this.active = true,
    required this.createdAt,
  });

  bool get hasDocument => docImageBase64.isNotEmpty;
  bool get isOwner => role == Catalog.ownerRole;

  factory EmployeeModel.fromMap(Map<String, dynamic> map) => EmployeeModel(
        id: parseString(map['id']),
        name: parseString(map['name']),
        phone: parseString(map['phone']),
        email: parseString(map['email']),
        role: parseString(map['role'], fallback: 'Staff'),
        nidNumber: parseString(map['nidNumber']),
        docImageBase64: parseString(map['docImageBase64']),
        active: parseBool(map['active'], fallback: true),
        createdAt: parseDate(map['createdAt']),
      );

  Map<String, dynamic> toProfileMap() => {
        'name': name.trim(),
        'phone': phone.trim(),
        'email': email.trim().toLowerCase(),
        'role': role,
        'nidNumber': nidNumber.trim(),
        'docImageBase64': docImageBase64,
        'active': active,
      };
}
