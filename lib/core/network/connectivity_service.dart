import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Is the phone connected to a network? Started once in `main.dart`; read
/// synchronously by [FirebaseClient] (to save instantly offline) and as a
/// stream by the sync-status pill.
///
/// "Online" means Wi-Fi / mobile data / ethernet is up. Firestore itself
/// queues writes while the network is down and sends them when it's back.
class ConnectivityService {
  ConnectivityService._();

  static final ConnectivityService instance = ConnectivityService._();

  bool _online = true;
  final _changes = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _sub;

  bool get isOnline => _online;

  /// Emits only when the state flips.
  Stream<bool> get onlineChanges => _changes.stream;

  Future<void> init() async {
    try {
      final connectivity = Connectivity();
      _set(_isUp(await connectivity.checkConnectivity()));
      _sub ??= connectivity.onConnectivityChanged.listen((r) => _set(_isUp(r)));
    } catch (e) {
      // Plugin unavailable (tests, unsupported platform) — assume online.
      debugPrint('Connectivity check unavailable: $e');
    }
  }

  static bool _isUp(List<ConnectivityResult> results) => results.any((r) => r != ConnectivityResult.none);

  void _set(bool online) {
    if (online == _online) return;
    _online = online;
    _changes.add(online);
  }

  /// For tests.
  @visibleForTesting
  void debugSetOnline(bool online) => _set(online);

  Future<void> dispose() async {
    await _sub?.cancel();
    _sub = null;
  }
}
