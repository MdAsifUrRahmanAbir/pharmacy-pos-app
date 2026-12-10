import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/utils/map_parsers.dart';
import '../../../../core/utils/password_hasher.dart';
import '../../../common_models/app_user_model.dart';
import 'legacy_migration.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(firebaseClientProvider));
});

/// Sign-in without Firebase Authentication, the same way as before:
/// every account (owner or employee) is a `users/{id}` doc holding the
/// email, shop (tenantId), role and a PBKDF2 hash of the password — never
/// the password itself. The signed-in id is remembered on the device.
class AuthRepository {
  static const String _userIdKey = 'session_user_id';

  final FirebaseClient _client;
  AuthRepository(this._client);

  // ---- device session ----

  Future<String?> readSavedUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  Future<void> saveUserId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userIdKey, id);
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userIdKey);
  }

  // ---- credentials ----

  /// Checks email + password against `users`. Returns the user id; throws
  /// [AppFailure] with a friendly message otherwise.
  ///
  /// An account from the old single-shop layout (root `employees`) is
  /// checked there and, if the password matches, the old shop is moved
  /// into the new layout first (see [LegacyMigration]).
  Future<String> signIn(String email, String password) async {
    var doc = await _findUser(email);
    // Offline the lookup only sees this phone's cache: an account never
    // used here can't be found, which isn't "wrong password".
    if (doc == null && !ConnectivityService.instance.isOnline) {
      throw const AppFailure(AppStrings.errOfflineSignIn);
    }
    if (doc == null) {
      final migration = LegacyMigration(_client);
      final legacy = await migration.findLegacyEmployee(email);
      if (legacy == null || !await _passwordMatches(legacy, password)) {
        throw const AppFailure(AppStrings.errInvalidLogin);
      }
      await migration.migrate();
      doc = await _findUser(email, fromServer: true);
      if (doc == null) throw const AppFailure(AppStrings.errInvalidLogin);
    }
    if (!await _passwordMatches(doc, password)) throw const AppFailure(AppStrings.errInvalidLogin);
    final user = AppUserModel.fromMap(doc);
    if (!user.active) throw const AppFailure(AppStrings.errAccountInactive);
    await saveUserId(user.uid);
    return user.uid;
  }

  Future<Map<String, dynamic>?> _findUser(String email, {bool fromServer = false}) async {
    final docs = await _client.getCollection(
      FirestoreCollections.users,
      filters: [FirestoreFilter('email', FirestoreOp.isEqualTo, email.trim().toLowerCase())],
      limit: 1,
      fromServer: fromServer,
    );
    return docs.isEmpty ? null : docs.first;
  }

  static Future<bool> _passwordMatches(Map<String, dynamic> doc, String password) {
    return PasswordHasher.verify(
      password: password,
      storedHash: parseString(doc['passwordHash']),
      storedSalt: parseString(doc['passwordSalt']),
      iterations: parseInt(doc['passwordIterations'], fallback: PasswordHasher.defaultIterations),
    );
  }

  /// Throws when another account already uses [email] (checked on the
  /// server, so a fresh install can't create a duplicate).
  Future<void> ensureEmailIsFree(String email, {String? exceptId}) async {
    final docs = await _client.getCollection(
      FirestoreCollections.users,
      filters: [FirestoreFilter('email', FirestoreOp.isEqualTo, email.trim().toLowerCase())],
      limit: 2,
      fromServer: true,
    );
    if (docs.any((d) => d['id'] != exceptId)) throw const AppFailure(AppStrings.errEmailInUse);
    // An account in the old layout that hasn't signed in since the update.
    if (exceptId == null && await LegacyMigration(_client).findLegacyEmployee(email) != null) {
      throw const AppFailure(AppStrings.errEmailInUse);
    }
  }
}
