import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_durations.dart';
import '../core/session/auth_session_controller.dart';
import '../core/session/auth_session_state.dart';
import '../features/account_status/presentation/screens/account_status_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/common_models/employee_model.dart';
import '../features/common_models/product_model.dart';
import '../features/common_models/sale_model.dart';
import '../features/customers/presentation/screens/customer_detail_screen.dart';
import '../features/customers/presentation/screens/customers_screen.dart';
import '../features/employees/presentation/screens/employee_form_screen.dart';
import '../features/employees/presentation/screens/employees_screen.dart';
import '../features/expenses/presentation/screens/expenses_screen.dart';
import '../features/invoices/presentation/screens/invoice_detail_screen.dart';
import '../features/legal/presentation/screens/policy_screen.dart';
import '../features/main_shell/presentation/screens/main_shell_screen.dart';
import '../features/onboarding/presentation/screens/welcome_screen.dart';
import '../features/payment_methods/presentation/screens/payment_methods_screen.dart';
import '../features/products/presentation/screens/product_form_screen.dart';
import '../features/reports/presentation/screens/reports_screen.dart';
import '../features/sell/presentation/screens/checkout_screen.dart';
import '../features/sell/presentation/screens/sale_success_screen.dart';
import '../features/shop_settings/presentation/screens/shop_settings_screen.dart';
import '../features/splash/presentation/screens/splash_screen.dart';
import '../features/stock_losses/presentation/screens/stock_losses_screen.dart';
import '../features/insights/presentation/screens/insights_screen.dart';
import '../features/subscription/presentation/screens/subscription_history_screen.dart';
import '../features/suppliers/presentation/screens/supplier_detail_screen.dart';
import '../features/suppliers/presentation/screens/suppliers_screen.dart';
import '../features/subscription/presentation/screens/subscription_screen.dart';
import '../features/subscription/presentation/screens/trial_success_screen.dart';
import 'page_transitions.dart';
import 'route_names.dart';

/// Re-runs the redirect when the session changes (sign-in, sign-out,
/// plan started, role changed).
class _RouterRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen<AuthSessionState>(authSessionControllerProvider, (prev, next) {
    if (prev?.status != next.status ||
        prev?.uid != next.uid ||
        prev?.needsSubscription != next.needsSubscription ||
        prev?.role != next.role) {
      refresh.ping();
    }
  });
  // Keep the branded splash on screen for a moment, like before.
  var splashDone = false;
  final splashTimer = Timer(AppDurations.splash, () {
    splashDone = true;
    refresh.ping();
  });
  ref.onDispose(() {
    splashTimer.cancel();
    refresh.dispose();
  });

  return GoRouter(
    initialLocation: RouteNames.splash,
    refreshListenable: refresh,
    redirect: (context, state) => _redirect(ref.read(authSessionControllerProvider), state.matchedLocation, splashDone),
    routes: [
      GoRoute(
        path: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteNames.login,
        pageBuilder: (context, state) => fadeSlidePage(state, const LoginScreen()),
      ),
      GoRoute(
        path: RouteNames.welcome,
        pageBuilder: (context, state) => fadeSlidePage(state, const WelcomeScreen()),
      ),
      GoRoute(
        path: RouteNames.register,
        pageBuilder: (context, state) => fadeSlidePage(state, const RegisterScreen()),
      ),
      GoRoute(
        path: RouteNames.policy,
        pageBuilder: (context, state) => fadeSlidePage(state, PolicyScreen(args: state.extra! as PolicyArgs)),
      ),
      GoRoute(
        path: RouteNames.accountDisabled,
        pageBuilder: (context, state) =>
            fadeSlidePage(state, const AccountStatusScreen(kind: AccountStatusKind.disabled)),
      ),
      GoRoute(
        path: RouteNames.waitingForOwner,
        pageBuilder: (context, state) =>
            fadeSlidePage(state, const AccountStatusScreen(kind: AccountStatusKind.waitingForOwner)),
      ),
      GoRoute(
        path: RouteNames.trialSuccess,
        pageBuilder: (context, state) => scaleInPage(state, const TrialSuccessScreen()),
      ),
      GoRoute(
        path: RouteNames.shell,
        pageBuilder: (context, state) => fadeSlidePage(state, const MainShellScreen()),
      ),

      // ---- Products ----
      GoRoute(
        path: RouteNames.productForm,
        pageBuilder: (context, state) =>
            fadeSlidePage(state, ProductFormScreen(product: state.extra as ProductModel?)),
      ),
      GoRoute(
        path: RouteNames.stockLosses,
        pageBuilder: (context, state) => fadeSlidePage(state, const StockLossesScreen()),
      ),

      // ---- Sell ----
      GoRoute(
        path: RouteNames.checkout,
        pageBuilder: (context, state) => fadeSlidePage(state, const CheckoutScreen()),
      ),
      GoRoute(
        path: RouteNames.saleSuccess,
        pageBuilder: (context, state) => scaleInPage(state, SaleSuccessScreen(sale: state.extra! as SaleModel)),
      ),

      // ---- Invoices ----
      GoRoute(
        path: RouteNames.invoiceDetail,
        pageBuilder: (context, state) =>
            fadeSlidePage(state, InvoiceDetailScreen(saleId: state.extra! as String)),
      ),

      // ---- Customers ----
      GoRoute(
        path: RouteNames.customers,
        pageBuilder: (context, state) => fadeSlidePage(state, const CustomersScreen()),
      ),
      GoRoute(
        path: RouteNames.customerDetail,
        pageBuilder: (context, state) =>
            fadeSlidePage(state, CustomerDetailScreen(customerId: state.extra! as String)),
      ),

      // ---- Suppliers ----
      GoRoute(
        path: RouteNames.suppliers,
        pageBuilder: (context, state) => fadeSlidePage(state, const SuppliersScreen()),
      ),
      GoRoute(
        path: RouteNames.supplierDetail,
        pageBuilder: (context, state) =>
            fadeSlidePage(state, SupplierDetailScreen(supplierId: state.extra! as String)),
      ),

      // ---- Others ----
      GoRoute(
        path: RouteNames.expenses,
        pageBuilder: (context, state) => fadeSlidePage(state, const ExpensesScreen()),
      ),
      GoRoute(
        path: RouteNames.employees,
        pageBuilder: (context, state) => fadeSlidePage(state, const EmployeesScreen()),
      ),
      GoRoute(
        path: RouteNames.employeeForm,
        pageBuilder: (context, state) =>
            fadeSlidePage(state, EmployeeFormScreen(employee: state.extra as EmployeeModel?)),
      ),
      GoRoute(
        path: RouteNames.reports,
        pageBuilder: (context, state) => fadeSlidePage(state, const ReportsScreen()),
      ),
      GoRoute(
        path: RouteNames.insights,
        pageBuilder: (context, state) => fadeSlidePage(state, const InsightsScreen()),
      ),
      GoRoute(
        path: RouteNames.shopSettings,
        pageBuilder: (context, state) => fadeSlidePage(state, const ShopSettingsScreen()),
      ),
      GoRoute(
        path: RouteNames.subscription,
        pageBuilder: (context, state) => fadeSlidePage(state, const SubscriptionScreen()),
      ),
      GoRoute(
        path: RouteNames.subscriptionHistory,
        pageBuilder: (context, state) => fadeSlidePage(state, const SubscriptionHistoryScreen()),
      ),
      GoRoute(
        path: RouteNames.paymentMethods,
        pageBuilder: (context, state) => fadeSlidePage(state, const PaymentMethodsScreen()),
      ),
    ],
  );
});

/// Launch routing:
///   not signed in                 → Welcome (→ Sign in / Create account)
///   user inactive                 → Account disabled
///   subscription status "none"    → Subscription (owner) / Waiting for owner
///   otherwise                     → Main shell (read-only banner if expired)
/// plus role checks on owner / manager screens.
String? _redirect(AuthSessionState s, String loc, bool splashDone) {
  if (loc == RouteNames.splash && !splashDone) return null;
  if (s.status == SessionStatus.loading) return null; // stay put until we know

  final isPublic = RouteNames.public.contains(loc);
  switch (s.status) {
    case SessionStatus.loading:
      return null;
    case SessionStatus.signedOut:
      if (loc == RouteNames.splash || !isPublic) return RouteNames.welcome;
      return null;
    case SessionStatus.disabled:
      return loc == RouteNames.accountDisabled ? null : RouteNames.accountDisabled;
    case SessionStatus.ready:
      break;
  }

  if (s.needsSubscription) {
    if (!s.isOwner) return loc == RouteNames.waitingForOwner ? null : RouteNames.waitingForOwner;
    const allowed = {
      RouteNames.subscription,
      RouteNames.subscriptionHistory,
      RouteNames.policy,
      RouteNames.trialSuccess,
    };
    return allowed.contains(loc) ? null : RouteNames.subscription;
  }

  const entry = {
    RouteNames.splash,
    RouteNames.welcome,
    RouteNames.login,
    RouteNames.register,
    RouteNames.accountDisabled,
    RouteNames.waitingForOwner,
  };
  if (entry.contains(loc)) return RouteNames.shell;

  const ownerOnly = {
    RouteNames.employees,
    RouteNames.employeeForm,
    RouteNames.paymentMethods,
    RouteNames.subscriptionHistory,
  };
  const managerOnly = {
    RouteNames.expenses,
    RouteNames.reports,
    RouteNames.insights,
    RouteNames.productForm,
    RouteNames.stockLosses,
    RouteNames.suppliers,
    RouteNames.supplierDetail,
  };
  if (ownerOnly.contains(loc) && !s.isOwner) return RouteNames.shell;
  if (managerOnly.contains(loc) && !s.canManageShop) return RouteNames.shell;
  return null;
}
