import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/session/auth_session_controller.dart';
import '../../../common_models/shop_settings_model.dart';
import '../../../common_models/tenant_model.dart';

final shopSettingsRepositoryProvider = Provider<ShopSettingsRepository>((ref) {
  return ShopSettingsRepository(ref.watch(firebaseClientProvider), ref.watch(currentTenantIdProvider) ?? '');
});

final shopSettingsProvider = StreamProvider<ShopSettingsModel>((ref) {
  if (ref.watch(currentTenantIdProvider) == null) return const Stream.empty();
  return ref.watch(shopSettingsRepositoryProvider).watch();
});

/// Keeps the shop doc (`tenants/{tid}` — what the admin site lists) in step
/// with Shop settings. Saving settings already updates both; this also
/// repairs shops whose settings were saved before that, the first time the
/// owner opens the app. Watched by the main shell.
final shopProfileSyncProvider = Provider<void>((ref) {
  if (!ref.watch(isOwnerProvider)) return;
  final tenant = ref.watch(authSessionControllerProvider.select((s) => s.tenant));
  final settings = ref.watch(shopSettingsProvider).value;
  if (tenant == null || settings == null || !settings.isConfigured) return;
  final changes = ShopSettingsRepository.profileChanges(settings, tenant);
  if (changes.isNotEmpty) unawaited(ref.read(shopSettingsRepositoryProvider).syncProfile(changes));
});

class ShopSettingsRepository {
  final FirebaseClient _client;
  final String _tenantId;
  ShopSettingsRepository(this._client, this._tenantId);

  Stream<ShopSettingsModel> watch() {
    return _client.streamDocument(FirestoreCollections.shopSettingsDoc(_tenantId)).map(ShopSettingsModel.fromMap);
  }

  /// Saves Shop settings and, in the same commit, the shop's name, owner,
  /// address and business type on `tenants/{tid}` so the admin site shows
  /// them. The shop doc's phone and email are left alone: they are the
  /// owner's WhatsApp / sign-in email and the free-trial keys, not the
  /// receipt contact details.
  Future<void> save(ShopSettingsModel settings) {
    return _client.runBatch((batch) {
      batch.set(FirestoreCollections.shopSettingsDoc(_tenantId), settings.toMap(), merge: true);
      batch.update(FirestoreCollections.tenantDoc(_tenantId), {
        ...profileFields(settings),
        'updatedAt': _client.serverTimestamp(),
      });
    });
  }

  Future<void> syncProfile(Map<String, dynamic> changes) {
    return _client.updateDocument(FirestoreCollections.tenantDoc(_tenantId), {
      ...changes,
      'updatedAt': _client.serverTimestamp(),
    });
  }

  /// The Shop settings fields mirrored on the shop doc.
  static Map<String, dynamic> profileFields(ShopSettingsModel s) => {
        'shopName': s.shopName.trim(),
        'ownerName': s.ownerName.trim(),
        'address': s.address.trim(),
        'businessType': s.businessType,
      };

  /// Fields where the shop doc differs from Shop settings (empty values in
  /// settings never overwrite the shop doc).
  static Map<String, dynamic> profileChanges(ShopSettingsModel s, TenantModel t) {
    final current = {
      'shopName': t.shopName,
      'ownerName': t.ownerName,
      'address': t.address,
      'businessType': t.businessType,
    };
    return {
      for (final e in profileFields(s).entries)
        if ((e.value as String).isNotEmpty && e.value != current[e.key]) e.key: e.value,
    };
  }
}
