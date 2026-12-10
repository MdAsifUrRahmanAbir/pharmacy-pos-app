/// Firestore collection names and doc paths.
///
/// Multi-tenant layout: every shop's data lives under `tenants/{tenantId}`.
/// The tenant id is the owner's Firebase Auth uid. Platform-wide docs
/// (plans, app config, users, trial claims) stay at the root.
class FirestoreCollections {
  FirestoreCollections._();

  // ---- Root collections ----
  static const String tenants = 'tenants';
  static const String users = 'users';
  static const String trialClaims = 'trial_claims';
  static const String subscriptionPlans = 'subscription_plans';
  static const String appConfig = 'app_config';
  static const String admins = 'admins';

  static const String appConfigPublicDoc = '$appConfig/public';

  static String userDoc(String uid) => '$users/$uid';
  /// One free trial per phone and per email: [key] is the shop's phone in
  /// E.164 (`+8801…`) or its email in lowercase.
  static String trialClaimDoc(String key) => '$trialClaims/${key.trim().toLowerCase()}';
  static String adminDoc(String uid) => '$admins/$uid';
  static String planDoc(String planId) => '$subscriptionPlans/$planId';

  // ---- Tenant-scoped ----
  static String tenantDoc(String tenantId) => '$tenants/$tenantId';

  static String products(String tenantId) => '${tenantDoc(tenantId)}/products';
  static String customers(String tenantId) => '${tenantDoc(tenantId)}/customers';
  static String sales(String tenantId) => '${tenantDoc(tenantId)}/sales';
  static String expenses(String tenantId) => '${tenantDoc(tenantId)}/expenses';
  static String employees(String tenantId) => '${tenantDoc(tenantId)}/employees';
  static String settings(String tenantId) => '${tenantDoc(tenantId)}/settings';
  static String paymentRequests(String tenantId) => '${tenantDoc(tenantId)}/payment_requests';
  static String subscriptionHistory(String tenantId) => '${tenantDoc(tenantId)}/subscription_history';
  static String paymentMethods(String tenantId) => '${tenantDoc(tenantId)}/payment_methods';
  static String heldSales(String tenantId) => '${tenantDoc(tenantId)}/held_sales';
  static String stockLosses(String tenantId) => '${tenantDoc(tenantId)}/stock_losses';
  static String suppliers(String tenantId) => '${tenantDoc(tenantId)}/suppliers';
  static String supplierTransactions(String tenantId) => '${tenantDoc(tenantId)}/supplier_transactions';

  static String shopSettingsDoc(String tenantId) => '${settings(tenantId)}/shop';

  static String productDoc(String tenantId, String id) => '${products(tenantId)}/$id';
  static String customerDoc(String tenantId, String id) => '${customers(tenantId)}/$id';
  static String saleDoc(String tenantId, String id) => '${sales(tenantId)}/$id';
  static String expenseDoc(String tenantId, String id) => '${expenses(tenantId)}/$id';
  static String employeeDoc(String tenantId, String id) => '${employees(tenantId)}/$id';
  static String paymentMethodDoc(String tenantId, String id) => '${paymentMethods(tenantId)}/$id';
  static String heldSaleDoc(String tenantId, String id) => '${heldSales(tenantId)}/$id';
  static String stockLossDoc(String tenantId, String id) => '${stockLosses(tenantId)}/$id';
  static String supplierDoc(String tenantId, String id) => '${suppliers(tenantId)}/$id';
  static String supplierTransactionDoc(String tenantId, String id) => '${supplierTransactions(tenantId)}/$id';
}
