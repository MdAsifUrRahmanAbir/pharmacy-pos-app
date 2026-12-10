import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/repositories/account_repository.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/common_models/app_user_model.dart';
import '../../features/common_models/tenant_model.dart';
import '../../features/subscription/presentation/controllers/purchase_controller.dart';
import '../constants/app_info.dart';
import 'auth_session_state.dart';

/// The signed-in session: saved user id → `users/{id}` → `tenants/{tenantId}`.
/// No Firebase Authentication — sign-in checks the password hash stored in
/// Firestore (see [AuthRepository]). Drives the router's redirect.
final authSessionControllerProvider =
    NotifierProvider<AuthSessionController, AuthSessionState>(AuthSessionController.new);

/// The shop every repository reads and writes. Null when signed out — the
/// repositories rebuild when it changes (sign-in, sign-out).
final currentTenantIdProvider = Provider<String?>((ref) {
  return ref.watch(authSessionControllerProvider.select((s) => s.tenantId));
});

/// True for the shop owner: shop settings, staff and the subscription.
final isOwnerProvider = Provider<bool>((ref) {
  return ref.watch(authSessionControllerProvider.select((s) => s.isOwner));
});

/// Owner or Manager: products, expenses, reports, voiding invoices.
final canManageShopProvider = Provider<bool>((ref) {
  return ref.watch(authSessionControllerProvider.select((s) => s.canManageShop));
});

/// Subscription expired → data visible, nothing new can be saved.
final isReadOnlyProvider = Provider<bool>((ref) {
  return ref.watch(authSessionControllerProvider.select((s) => s.isReady && s.isReadOnly));
});

class AuthSessionController extends Notifier<AuthSessionState> {
  StreamSubscription<AppUserModel?>? _userSub;
  StreamSubscription<TenantModel?>? _tenantSub;
  String? _watchedTenantId;
  String? _startedUid;

  @override
  AuthSessionState build() {
    ref.onDispose(_cancelDocs);
    unawaited(_restore());
    return const AuthSessionState();
  }

  /// App start: reopen the account saved on this device, if any.
  Future<void> _restore() async {
    String? uid;
    try {
      uid = await ref.read(authRepositoryProvider).readSavedUserId();
    } catch (_) {}
    if (uid == null || uid.isEmpty) {
      state = const AuthSessionState(status: SessionStatus.signedOut);
    } else {
      _start(uid);
    }
  }

  /// Email + password against Firestore. Throws [AppFailure] on bad input.
  Future<void> signIn(String email, String password) async {
    final uid = await ref.read(authRepositoryProvider).signIn(email, password);
    _start(uid);
  }

  /// Create account → shop + owner in Firestore → signed in. The router
  /// then opens Subscription (the new shop has no plan yet).
  Future<void> register(ShopRegistration registration) async {
    await ref.read(authRepositoryProvider).ensureEmailIsFree(registration.email);
    final uid = await ref.read(accountRepositoryProvider).createShop(registration);
    await ref.read(authRepositoryProvider).saveUserId(uid);
    _start(uid);
  }

  /// Clears the saved session. The cart empties itself (it listens to the
  /// session) and the router goes to Welcome.
  Future<void> signOut() async {
    _cancelDocs();
    _startedUid = null;
    await ref.read(authRepositoryProvider).clearSession();
    state = const AuthSessionState(status: SessionStatus.signedOut);
  }

  void _cancelDocs() {
    _userSub?.cancel();
    _tenantSub?.cancel();
    _userSub = null;
    _tenantSub = null;
    _watchedTenantId = null;
  }

  void _start(String uid) {
    _cancelDocs();
    state = AuthSessionState(status: SessionStatus.loading, uid: uid);
    _userSub = ref.read(accountRepositoryProvider).watchUser(uid).listen(
          _onUser,
          onError: (_) {
            if (state.user == null) signOut();
          },
        );
  }

  void _onUser(AppUserModel? user) {
    if (user == null) {
      // The account was deleted — forget it on this device.
      signOut();
      return;
    }
    if (!user.active) {
      _tenantSub?.cancel();
      _watchedTenantId = null;
      state = state.copyWith(status: SessionStatus.disabled, user: user, email: user.email, clearTenant: true);
      return;
    }
    state = state.copyWith(
      user: user,
      email: user.email,
      status: state.tenant == null ? SessionStatus.loading : null,
    );
    if (_watchedTenantId != user.tenantId) {
      _tenantSub?.cancel();
      _watchedTenantId = user.tenantId;
      _tenantSub = ref.read(accountRepositoryProvider).watchTenant(user.tenantId).listen(
            _onTenant,
            onError: (_) => state = state.copyWith(status: SessionStatus.disabled, clearTenant: true),
          );
    }
  }

  void _onTenant(TenantModel? tenant) {
    if (tenant == null) {
      // The shop is gone — nothing this account can do.
      state = state.copyWith(status: SessionStatus.disabled, clearTenant: true);
      return;
    }
    state = state.copyWith(tenant: tenant, status: SessionStatus.ready);
    _onReady();
  }

  /// Once per sign-in: measure the server clock. (The cart picks the
  /// signed-in person as "served by" itself.)
  void _onReady() {
    final uid = state.uid;
    if (uid == null || _startedUid == uid) return;
    _startedUid = uid;
    // Google Play purchases — hidden until Play Billing is switched on.
    final mobile = !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
    if (AppInfo.playBillingEnabled && state.isOwner && mobile) ref.read(purchaseControllerProvider);
    unawaited(ref.read(accountRepositoryProvider).syncServerClock(uid).then((_) {
      // Re-emit so read-only / days-left use the corrected clock.
      if (_startedUid == uid) state = state.copyWith();
    }));
  }
}
