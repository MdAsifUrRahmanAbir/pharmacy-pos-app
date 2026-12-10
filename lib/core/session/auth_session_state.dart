import '../../features/common_models/app_user_model.dart';
import '../../features/common_models/employee_model.dart';
import '../../features/common_models/subscription_models.dart';
import '../../features/common_models/tenant_model.dart';
import '../constants/catalog.dart';

enum SessionStatus {
  /// Reading the saved session / the user and tenant docs.
  loading,

  /// Nobody signed in → Welcome.
  signedOut,

  /// `users/{uid}.active == false` → "Account disabled".
  disabled,

  /// Signed in, profile and shop loaded.
  ready,
}

/// Who is signed in, their shop, role and plan — everything the router and
/// the role / read-only checks need.
class AuthSessionState {
  final SessionStatus status;
  final String? uid;
  final String? email;
  final AppUserModel? user;
  final TenantModel? tenant;

  const AuthSessionState({
    this.status = SessionStatus.loading,
    this.uid,
    this.email,
    this.user,
    this.tenant,
  });

  bool get isReady => status == SessionStatus.ready;

  /// Only an active member gets a tenant id — every repository is scoped
  /// to it.
  String? get tenantId => user != null && user!.active ? user!.tenantId : null;

  AppRole get role => user?.role ?? AppRole.staff;
  bool get isOwner => isReady && role.isOwner;
  bool get canManageShop => isReady && role.canManageShop;

  ShopSubscriptionModel get subscription => tenant?.subscription ?? const ShopSubscriptionModel();

  /// A new shop that hasn't picked a plan or started the trial.
  bool get needsSubscription => tenant != null && subscription.status == SubscriptionStatus.none;

  /// Expired (or never started): data stays visible, nothing new can be
  /// written. Uses the server-corrected clock.
  bool get isReadOnly => !subscription.isUsable;

  int? get daysLeft => subscription.daysLeft;

  int get employeeCount => tenant?.employeeCount ?? 0;
  int? get maxEmployees => subscription.maxEmployees;
  bool get canAddEmployee => subscription.canAddEmployee(employeeCount);

  /// The signed-in person as an employee — the default "served by".
  EmployeeModel? get asEmployee {
    final u = user;
    if (u == null) return null;
    return EmployeeModel(
      id: u.uid,
      name: u.name,
      phone: u.phone,
      email: u.email,
      role: switch (u.role) {
        AppRole.owner => Catalog.ownerRole,
        AppRole.manager => Catalog.managerRole,
        AppRole.cashier => 'Cashier',
        AppRole.staff => 'Staff',
      },
      createdAt: DateTime.now(),
    );
  }

  AuthSessionState copyWith({
    SessionStatus? status,
    String? uid,
    String? email,
    AppUserModel? user,
    TenantModel? tenant,
    bool clearUser = false,
    bool clearTenant = false,
  }) {
    return AuthSessionState(
      status: status ?? this.status,
      uid: uid ?? this.uid,
      email: email ?? this.email,
      user: clearUser ? null : (user ?? this.user),
      tenant: clearTenant ? null : (tenant ?? this.tenant),
    );
  }
}
