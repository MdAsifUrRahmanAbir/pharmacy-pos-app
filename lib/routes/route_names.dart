class RouteNames {
  RouteNames._();

  static const String splash = '/';
  static const String login = '/login';
  static const String shell = '/main';

  // Onboarding / account
  static const String welcome = '/welcome';
  static const String register = '/register';
  static const String policy = '/policy'; // extra: PolicyArgs
  static const String accountDisabled = '/account/disabled';
  static const String waitingForOwner = '/account/waiting';
  static const String trialSuccess = '/subscription/trial-started';

  /// Reachable while signed out.
  static const Set<String> public = {splash, welcome, login, register, policy};

  // Products
  static const String productForm = '/products/form'; // extra: ProductModel? (edit)
  static const String stockLosses = '/products/damage-waste';

  // Sell
  static const String checkout = '/sell/checkout';
  static const String saleSuccess = '/sell/success'; // extra: SaleModel

  // Invoices
  static const String invoiceDetail = '/invoices/detail'; // extra: String saleId

  // Customers
  static const String customers = '/customers';
  static const String customerDetail = '/customers/detail'; // extra: String customerId

  // Suppliers
  static const String suppliers = '/suppliers';
  static const String supplierDetail = '/suppliers/detail'; // extra: String supplierId

  // Others
  static const String expenses = '/expenses';
  static const String employees = '/employees';
  static const String employeeForm = '/employees/form'; // extra: EmployeeModel? (edit)
  static const String reports = '/reports';
  static const String insights = '/reports/insights';
  static const String shopSettings = '/settings/shop';
  static const String subscription = '/settings/subscription';
  static const String subscriptionHistory = '/settings/subscription/history';
  static const String paymentMethods = '/settings/payment-methods';
}
