import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_colors.dart';
import 'core/constants/app_info.dart';
import 'core/network/connectivity_service.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/currency_formatter.dart';
import 'core/widgets/utility/connection_pill.dart';
import 'features/shop_settings/data/repositories/shop_settings_repository.dart';
import 'demo_seed.dart';
import 'firebase_options.dart';
import 'routes/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } on UnsupportedError {
    // firebase_options.dart is still the placeholder — fall back to the
    // native config (android/app/google-services.json, iOS plist).
    await Firebase.initializeApp();
  }

  // App Check: only the genuine app (Play Integrity / App Attest) may call
  // Firestore, Auth and Functions once enforcement is on in the console.
  // Debug builds use the debug provider — register the token it logs.
  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode ? const AndroidDebugProvider() : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode ? const AppleDebugProvider() : const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
  } catch (e) {
    debugPrint('App Check not activated: $e');
  }

  // Watches Wi-Fi / mobile data: saves go straight to the offline cache
  // when there's no network, and the connection pill shows the state.
  await ConnectivityService.instance.init();

  // Offline-first: every read/write works from the on-device cache and
  // syncs when the connection returns.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // Empty project → plans, app config and two demo shops (see
  // `demo_seed.dart`). Gives up after 45 s (e.g. offline) so the app never hangs.
  if (seedDemoData) {
    await DemoSeed.bootstrap().timeout(const Duration(seconds: 45), onTimeout: () {});
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppColors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.surface,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const ProviderScope(child: PosApp()));
}

class PosApp extends ConsumerWidget {
  const PosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    // Keep the currency symbol in sync with Shop settings.
    final symbol = ref.watch(shopSettingsProvider.select((s) => s.value?.currencySymbol));
    if (symbol != null && symbol.isNotEmpty) CurrencyFormatter.symbol = symbol;

    return MaterialApp.router(
      title: AppInfo.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      routerConfig: router,
      // Offline / syncing / synced pill above every screen.
      builder: (context, child) => Stack(children: [child ?? const SizedBox.shrink(), const ConnectionPill()]),
    );
  }
}
