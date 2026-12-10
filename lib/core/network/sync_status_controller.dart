import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_durations.dart';
import 'connectivity_service.dart';

/// What the connection pill shows.
enum SyncStatus {
  /// Connected, nothing to report — the pill is hidden.
  online,

  /// No network: sales, products, customers… are saved on the phone.
  offline,

  /// Back online, sending the changes made offline.
  syncing,

  /// Every change reached the server (shown briefly, then hidden).
  synced,
}

/// Waits until every local Firestore write has reached the server.
/// Overridable in tests.
final pendingWritesWaiterProvider = Provider<Future<void> Function()>((ref) {
  return () => FirebaseFirestore.instance.waitForPendingWrites();
});

/// Offline → (net returns) → syncing → synced → online.
final syncStatusProvider = NotifierProvider<SyncStatusController, SyncStatus>(SyncStatusController.new);

class SyncStatusController extends Notifier<SyncStatus> {
  StreamSubscription<bool>? _sub;
  Timer? _hideTimer;
  int _generation = 0;

  @override
  SyncStatus build() {
    final service = ConnectivityService.instance;
    _sub = service.onlineChanges.listen(_onChange);
    ref.onDispose(() {
      _sub?.cancel();
      _hideTimer?.cancel();
    });
    return service.isOnline ? SyncStatus.online : SyncStatus.offline;
  }

  Future<void> _onChange(bool online) async {
    _hideTimer?.cancel();
    final generation = ++_generation;
    if (!online) {
      state = SyncStatus.offline;
      return;
    }
    if (state != SyncStatus.offline) return;
    state = SyncStatus.syncing;
    try {
      await ref.read(pendingWritesWaiterProvider)().timeout(AppDurations.syncTimeout);
    } catch (_) {
      // Still syncing in the background; don't keep the pill up forever.
    }
    if (generation != _generation) return; // went offline again meanwhile
    state = SyncStatus.synced;
    _hideTimer = Timer(AppDurations.syncedVisible, () {
      if (generation == _generation) state = SyncStatus.online;
    });
  }
}
