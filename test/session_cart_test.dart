import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/core/session/auth_session_controller.dart';
import 'package:pharmacy_pos/core/session/auth_session_state.dart';
import 'package:pharmacy_pos/features/sell/presentation/controllers/cart_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Regression: signing out while the cart was alive threw
  // CircularDependencyError (cart → shop settings → session → cart).
  test('sign out with a live cart does not create a provider cycle', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(cartControllerProvider);
    await Future<void>.delayed(Duration.zero); // let the session restore
    expect(container.read(authSessionControllerProvider).status, SessionStatus.signedOut);

    await container.read(authSessionControllerProvider.notifier).signOut();

    expect(container.read(authSessionControllerProvider).status, SessionStatus.signedOut);
    expect(container.read(cartControllerProvider).employee, isNull);
    expect(container.read(cartControllerProvider).isEmpty, isTrue);
  });
}
