import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/catalog.dart';
import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/utils/map_parsers.dart';
import '../../../../core/utils/password_hasher.dart';
import '../../../../core/utils/server_clock.dart';
import '../../../common_models/app_config_model.dart';
import '../../../common_models/app_user_model.dart';
import '../../../common_models/employee_model.dart';
import '../../../common_models/shop_settings_model.dart';
import '../../../common_models/subscription_models.dart';
import '../../../common_models/tenant_model.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return AccountRepository(ref.watch(firebaseClientProvider));
});

/// `app_config/public`: payment mode, WhatsApp help number, legal links.
final appConfigProvider = StreamProvider<AppConfigModel>((ref) {
  return ref.watch(accountRepositoryProvider).watchAppConfig();
});

/// What the owner fills in on Create account.
class ShopRegistration {
  final String ownerName;
  final String email;
  final String whatsAppE164; // also the shop phone and the trial-claim key
  final String password;
  final String address;
  final String country; // ISO-2

  const ShopRegistration({
    required this.ownerName,
    required this.email,
    required this.whatsAppE164,
    required this.password,
    required this.address,
    required this.country,
  });
}

/// Users, tenants and app config — the documents the session is built on.
class AccountRepository {
  final FirebaseClient _client;
  AccountRepository(this._client);

  Stream<AppUserModel?> watchUser(String uid) {
    return _client
        .streamDocument(FirestoreCollections.userDoc(uid), waitForServerIfMissing: true)
        .map((doc) => doc == null ? null : AppUserModel.fromMap(doc));
  }

  Stream<TenantModel?> watchTenant(String tenantId) {
    return _client
        .streamDocument(FirestoreCollections.tenantDoc(tenantId), waitForServerIfMissing: true)
        .map((doc) => doc == null ? null : TenantModel.fromMap(doc));
  }

  Stream<AppConfigModel> watchAppConfig() {
    return _client.streamDocument(FirestoreCollections.appConfigPublicDoc).map(AppConfigModel.fromMap);
  }

  /// Creates a new shop and its owner account in one commit:
  /// `tenants/{tid}`, `users/{uid}` (with the password hash),
  /// `tenants/{tid}/settings/shop` and the owner's staff profile.
  /// Returns the new user id (the caller saves it as the session).
  Future<String> createShop(ShopRegistration r) async {
    final tenantId = _client.newId(FirestoreCollections.tenants);
    final uid = _client.newId(FirestoreCollections.users);
    final hash = await PasswordHasher.hash(r.password);

    final user = AppUserModel(
      uid: uid,
      tenantId: tenantId,
      role: AppRole.owner,
      name: r.ownerName,
      email: r.email,
      phone: r.whatsAppE164,
    );
    final tenant = TenantModel(
      id: tenantId,
      ownerName: r.ownerName,
      phone: r.whatsAppE164,
      email: r.email,
      address: r.address,
      businessType: Catalog.businessTypes.first.$2,
      country: r.country,
      currency: PlanCurrency.codeFor(r.country),
    );
    // Shop name is left empty — the dashboard's "Set up your shop" banner
    // asks for it, as before.
    final settings = ShopSettingsModel(
      ownerName: r.ownerName.trim(),
      phone: r.whatsAppE164,
      email: r.email.trim().toLowerCase(),
      address: r.address.trim(),
      currencySymbol: PlanCurrency.symbolFor(r.country),
    );
    final owner = EmployeeModel(
      id: uid,
      name: r.ownerName,
      phone: r.whatsAppE164,
      email: r.email,
      role: Catalog.ownerRole,
      createdAt: DateTime.now(),
    );

    await _client.runBatch((batch) {
      batch.set(FirestoreCollections.tenantDoc(tenantId), {
        ...tenant.toProfileMap(),
        'ownerId': uid,
        'employeeCount': 0,
        'subscription': ShopSubscriptionModel.initialMap(),
        'createdAt': _client.serverTimestamp(),
        'updatedAt': _client.serverTimestamp(),
      });
      batch.set(FirestoreCollections.userDoc(uid), {
        ...user.toNewMap(),
        ...hash.toMap(),
        'createdAt': _client.serverTimestamp(),
      });
      batch.set(FirestoreCollections.shopSettingsDoc(tenantId), settings.toMap(), merge: true);
      batch.set(FirestoreCollections.employeeDoc(tenantId, uid), {
        ...owner.toProfileMap(),
        'createdAt': toTimestamp(owner.createdAt),
      });
    }, waitForServer: true);
    return uid;
  }

  /// Measures server time − device time: writes a server timestamp to
  /// `users/{uid}.lastSeenAt` and reads it back. Offline it keeps the
  /// last known offset.
  Future<void> syncServerClock(String uid) async {
    try {
      final before = DateTime.now();
      await _client
          .updateDocument(FirestoreCollections.userDoc(uid), {'lastSeenAt': _client.serverTimestamp()},
              waitForServer: true)
          .timeout(const Duration(seconds: 10));
      final after = DateTime.now();
      final doc = await _client.getDocument(FirestoreCollections.userDoc(uid), fromServer: true);
      final server = parseDateOrNull(doc?['lastSeenAt']);
      if (server == null) return;
      // The server stamped the write somewhere between before and after.
      ServerClock.sync(server, before.add(after.difference(before) ~/ 2));
    } catch (_) {
      // Offline — keep the previous offset.
    }
  }
}
