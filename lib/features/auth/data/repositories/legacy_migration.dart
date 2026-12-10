import '../../../../core/constants/catalog.dart';
import '../../../../core/constants/firestore_collections.dart';
import '../../../../core/network/firebase_client.dart';
import '../../../../core/utils/map_parsers.dart';
import '../../../../core/utils/phone_utils.dart';
import '../../../common_models/app_user_model.dart';
import '../../../common_models/subscription_models.dart';

/// Moves the shop from the old single-shop layout (root `employees`,
/// `products`, `customers`, `sales`, `expenses`, `settings/*`) into
/// `tenants/legacy/...`, keeping every document id so invoices still point
/// at the right products, customers and staff. Each old employee gets a
/// `users` doc with their existing password hash, so the same email and
/// password keep working.
///
/// Runs once, the first time an old account signs in. The old root data is
/// left untouched (delete it from the console once you're happy).
class LegacyMigration {
  static const String tenantId = 'legacy';

  // Root collections of the old layout.
  static const String _employees = 'employees';
  static const String _products = 'products';
  static const String _customers = 'customers';
  static const String _sales = 'sales';
  static const String _expenses = 'expenses';
  static const String _shopDoc = 'settings/shop';
  static const String _subscriptionDoc = 'settings/subscription';

  /// Firestore allows 500 writes per commit; stay well under it.
  static const int _chunk = 400;

  final FirebaseClient _client;
  LegacyMigration(this._client);

  /// The old employee doc for [email], or null.
  Future<Map<String, dynamic>?> findLegacyEmployee(String email) async {
    final docs = await _client.getCollection(
      _employees,
      filters: [FirestoreFilter('email', FirestoreOp.isEqualTo, email.trim().toLowerCase())],
      limit: 1,
      fromServer: true,
    );
    return docs.isEmpty ? null : docs.first;
  }

  Future<void> migrate() async {
    final tenantPath = FirestoreCollections.tenantDoc(tenantId);
    final existing = await _client.getDocument(tenantPath, fromServer: true);
    if (existing != null && existing['migrating'] != true) {
      // Already moved — just make sure every old employee can sign in.
      await _copyAccounts(
        await _client.getCollection(_employees, fromServer: true),
        ownerId: parseString(existing['ownerId']),
        profiles: false,
      );
      return;
    }

    final employees = await _client.getCollection(_employees, fromServer: true);
    final shop = await _client.getDocument(_shopDoc, fromServer: true) ?? const <String, dynamic>{};
    final oldSub = await _client.getDocument(_subscriptionDoc, fromServer: true);

    final owner = employees.where((e) => e['role'] == Catalog.ownerRole).firstOrNull ??
        employees.where((e) => e['role'] == Catalog.managerRole).firstOrNull ??
        employees.first;
    final ownerId = parseString(owner['id']);
    final staffCount = employees.where((e) => e['id'] != ownerId && parseBool(e['active'], fallback: true)).length;
    final rawPhone = parseString(shop['phone']);

    // 1. The shop, marked "migrating" so the copies below are allowed even
    //    if the old plan has expired.
    if (existing == null) {
      await _client.setDocument(tenantPath, {
        'ownerId': ownerId,
        'migrating': true,
        'shopName': parseString(shop['shopName']),
        'ownerName': parseString(shop['ownerName'], fallback: parseString(owner['name'])),
        'phone': rawPhone.isEmpty ? '' : PhoneUtils.toE164(PhoneUtils.bangladeshDialCode, rawPhone),
        'email': parseString(shop['email'], fallback: parseString(owner['email'])),
        'address': parseString(shop['address']),
        'businessType': parseString(shop['businessType']),
        'country': PlanCurrency.bangladesh,
        'currency': PlanCurrency.bdt,
        'employeeCount': staffCount,
        'subscription': _subscriptionFrom(oldSub),
        'createdAt': _client.serverTimestamp(),
        'updatedAt': _client.serverTimestamp(),
      }, waitForServer: true);
    }

    // 2. Shop data, same ids.
    for (final (from, to) in [
      (_products, FirestoreCollections.products(tenantId)),
      (_customers, FirestoreCollections.customers(tenantId)),
      (_sales, FirestoreCollections.sales(tenantId)),
      (_expenses, FirestoreCollections.expenses(tenantId)),
    ]) {
      final docs = await _client.getCollection(from, fromServer: true);
      await _writeAll([for (final d in docs) ('$to/${d['id']}', _withoutId(d))]);
    }
    if (shop.isNotEmpty) {
      await _client.setDocument(FirestoreCollections.shopSettingsDoc(tenantId), _withoutId(shop),
          merge: true, waitForServer: true);
    }

    // 3. Staff profiles + sign-in accounts.
    await _copyAccounts(employees, ownerId: ownerId);

    // 4. Done — normal rules from now on.
    await _client.updateDocument(tenantPath, {'migrating': false, 'updatedAt': _client.serverTimestamp()},
        waitForServer: true);
  }

  Future<void> _copyAccounts(
    List<Map<String, dynamic>> employees, {
    required String ownerId,
    bool profiles = true,
  }) async {
    final writes = <(String, Map<String, dynamic>)>[];
    for (final e in employees) {
      final id = parseString(e['id']);
      final isOwner = id == ownerId;
      final role = isOwner ? AppRole.owner : AppRole.fromLabel(parseString(e['role']));
      final profile = _withoutId(e)
        ..removeWhere((k, _) => k.startsWith('password'))
        ..['role'] = isOwner ? Catalog.ownerRole : (role.isOwner ? Catalog.managerRole : parseString(e['role']));
      if (profiles) writes.add((FirestoreCollections.employeeDoc(tenantId, id), profile));
      writes.add((
        FirestoreCollections.userDoc(id),
        {
          'tenantId': tenantId,
          'role': role.isOwner && !isOwner ? AppRole.manager.key : role.key,
          'name': parseString(e['name']),
          'email': parseString(e['email']).trim().toLowerCase(),
          'phone': parseString(e['phone']),
          'active': parseBool(e['active'], fallback: true),
          'passwordHash': parseString(e['passwordHash']),
          'passwordSalt': parseString(e['passwordSalt']),
          'passwordIterations': e['passwordIterations'] ?? 60000,
          'passwordAlgorithm': parseString(e['passwordAlgorithm'], fallback: 'pbkdf2-sha256'),
        },
      ));
    }
    await _writeAll(writes, merge: true);
  }

  Future<void> _writeAll(List<(String, Map<String, dynamic>)> writes, {bool merge = false}) async {
    for (var i = 0; i < writes.length; i += _chunk) {
      final part = writes.sublist(i, i + _chunk > writes.length ? writes.length : i + _chunk);
      await _client.runBatch((batch) {
        for (final (path, data) in part) {
          batch.set(path, data, merge: merge);
        }
      }, waitForServer: true);
    }
  }

  static Map<String, dynamic> _withoutId(Map<String, dynamic> d) => {...d}..remove('id');

  /// Old `settings/subscription` → the new `subscription` map. An old trial
  /// counts as the shop's free trial.
  static Map<String, dynamic> _subscriptionFrom(Map<String, dynamic>? old) {
    if (old == null) return ShopSubscriptionModel.initialMap();
    final oldPlan = parseString(old['planId']);
    final wasTrial = oldPlan == 'trial' || oldPlan == SubscriptionPlanModel.freeTrialId || old['status'] == 'trial';
    final status = parseString(old['status'], fallback: 'none');
    return {
      'planId': wasTrial ? SubscriptionPlanModel.freeTrialId : oldPlan,
      'planName': parseString(old['planName']),
      'status': status,
      'startedAt': old['startedAt'],
      'expiresAt': old['expiresAt'],
      'maxEmployees': null, // old plans had no employee limit
      'trialStartedAt': wasTrial ? old['startedAt'] : null,
      'source': wasTrial ? SubscriptionSource.trial.key : SubscriptionSource.manual.key,
      'playPurchaseToken': null,
    };
  }
}
