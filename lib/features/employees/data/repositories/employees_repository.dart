import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/utils/map_parsers.dart';
import '../../../../core/utils/password_hasher.dart';
import '../../../common_models/app_user_model.dart';
import '../../../common_models/employee_model.dart';

final employeesRepositoryProvider = Provider<EmployeesRepository>((ref) {
  return EmployeesRepository(ref.watch(firebaseClientProvider), ref.watch(currentTenantIdProvider) ?? '');
});

final employeesStreamProvider = StreamProvider<List<EmployeeModel>>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(employeesRepositoryProvider).watchEmployees();
});

/// Staff of the current shop. Each employee has:
///  * `users/{id}` — sign-in email, PBKDF2 password hash, shop and role
///    (what the login screen checks);
///  * `tenants/{tid}/employees/{id}` — the profile shown in the app.
///
/// Passwords are never written in plain text: each one is hashed with
/// PBKDF2-SHA256 and a random per-employee salt (see [PasswordHasher]).
class EmployeesRepository {
  final FirebaseClient _client;
  final String _tenantId;
  EmployeesRepository(this._client, this._tenantId);

  Stream<List<EmployeeModel>> watchEmployees() {
    return _client
        .streamCollection(FirestoreCollections.employees(_tenantId), orderBy: 'name')
        .map((docs) => docs.map(EmployeeModel.fromMap).toList());
  }

  Future<EmployeeModel?> getEmployee(String id) async {
    final doc = await _client.getDocument(FirestoreCollections.employeeDoc(_tenantId, id));
    return doc == null ? null : EmployeeModel.fromMap(doc);
  }

  /// Creates the sign-in account and profile. [canAdd] comes from the
  /// session (plan limit vs. `employeeCount`).
  Future<void> addEmployee(EmployeeModel employee, {required String password, required bool canAdd}) async {
    if (!canAdd) throw const AppFailure(AppStrings.errEmployeeLimit);
    final role = AppRole.fromLabel(employee.role);
    if (role.isOwner) throw const AppFailure(AppStrings.errSecondOwner);
    await _ensureEmailIsFree(employee.email);
    final hash = await PasswordHasher.hash(password);

    final uid = _client.newId(FirestoreCollections.users);
    final user = AppUserModel(
      uid: uid,
      tenantId: _tenantId,
      role: role,
      name: employee.name,
      email: employee.email,
      phone: employee.phone,
      active: employee.active,
    );
    await _client.runBatch((batch) {
      batch.set(FirestoreCollections.userDoc(uid), {
        ...user.toNewMap(),
        ...hash.toMap(),
        'createdAt': _client.serverTimestamp(),
      });
      batch.set(FirestoreCollections.employeeDoc(_tenantId, uid), {
        ...employee.toProfileMap(),
        'createdAt': toTimestamp(employee.createdAt),
      });
      if (employee.active) {
        batch.update(FirestoreCollections.tenantDoc(_tenantId), {'employeeCount': _client.increment(1)});
      }
    }, waitForServer: true);
  }

  /// Updates the profile and sign-in account; the password changes only
  /// when [newPassword] is provided. Turning [EmployeeModel.active] on or
  /// off moves the employee counter.
  Future<void> updateEmployee(
    EmployeeModel employee, {
    required EmployeeModel previous,
    required bool canAdd,
    String? newPassword,
  }) async {
    final isOwnerProfile = previous.isOwner;
    final role = isOwnerProfile ? AppRole.owner : AppRole.fromLabel(employee.role);
    if (!isOwnerProfile && role.isOwner) throw const AppFailure(AppStrings.errSecondOwner);
    final activeChanged = !isOwnerProfile && previous.active != employee.active;
    if (activeChanged && employee.active && !canAdd) throw const AppFailure(AppStrings.errEmployeeLimit);
    await _ensureEmailIsFree(employee.email, exceptId: employee.id);
    final hash = newPassword == null || newPassword.isEmpty ? null : await PasswordHasher.hash(newPassword);
    final active = isOwnerProfile || employee.active;

    await _client.runBatch((batch) {
      batch.update(FirestoreCollections.employeeDoc(_tenantId, employee.id), {
        ...employee.toProfileMap(),
        if (isOwnerProfile) ...{'role': previous.role, 'active': true},
      });
      batch.set(
        FirestoreCollections.userDoc(employee.id),
        {
          'tenantId': _tenantId,
          'name': employee.name.trim(),
          'email': employee.email.trim().toLowerCase(),
          'phone': employee.phone.trim(),
          'role': role.key,
          'active': active,
          ...?hash?.toMap(),
        },
        merge: true,
      );
      if (activeChanged) {
        batch.update(FirestoreCollections.tenantDoc(_tenantId), {
          'employeeCount': _client.increment(employee.active ? 1 : -1),
        });
      }
    }, waitForServer: true);
  }

  /// Soft remove: the employee can no longer sign in; past sales keep
  /// their name.
  Future<void> removeEmployee(EmployeeModel employee) async {
    if (employee.isOwner) throw const AppFailure(AppStrings.errRemoveOwner);
    await _client.runBatch((batch) {
      batch.update(FirestoreCollections.employeeDoc(_tenantId, employee.id), {'active': false});
      batch.set(FirestoreCollections.userDoc(employee.id), {'active': false}, merge: true);
      if (employee.active) {
        batch.update(FirestoreCollections.tenantDoc(_tenantId), {'employeeCount': _client.increment(-1)});
      }
    }, waitForServer: true);
  }

  /// Emails are unique across all shops — the login looks them up.
  Future<void> _ensureEmailIsFree(String email, {String? exceptId}) async {
    final docs = await _client.getCollection(
      FirestoreCollections.users,
      filters: [FirestoreFilter('email', FirestoreOp.isEqualTo, email.trim().toLowerCase())],
      limit: 2,
    );
    if (docs.any((d) => d['id'] != exceptId)) throw const AppFailure(AppStrings.errEmailTaken);
  }
}
