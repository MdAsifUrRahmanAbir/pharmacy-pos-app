import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_pos/core/constants/app_strings.dart';
import 'package:pharmacy_pos/core/network/connectivity_service.dart';
import 'package:pharmacy_pos/core/network/firebase_client.dart';
import 'package:pharmacy_pos/core/network/firebase_client_exception.dart';
import 'package:pharmacy_pos/core/network/sync_status_controller.dart';

void main() {
  final net = ConnectivityService.instance;

  setUp(() => net.debugSetOnline(true));

  group('connection pill status', () {
    test('offline → back online → syncing → synced → hidden', () {
      fakeAsync((async) {
        final pending = Completer<void>();
        final container = ProviderContainer(
          overrides: [pendingWritesWaiterProvider.overrideWithValue(() => pending.future)],
        );
        addTearDown(container.dispose);
        final sub = container.listen(syncStatusProvider, (_, _) {});
        addTearDown(sub.close);

        expect(sub.read(), SyncStatus.online);

        net.debugSetOnline(false);
        async.flushMicrotasks();
        expect(sub.read(), SyncStatus.offline);

        net.debugSetOnline(true);
        async.flushMicrotasks();
        expect(sub.read(), SyncStatus.syncing, reason: 'waiting for Firestore to send the offline changes');

        pending.complete();
        async.flushMicrotasks();
        expect(sub.read(), SyncStatus.synced);

        async.elapse(const Duration(seconds: 3));
        expect(sub.read(), SyncStatus.online, reason: '"All changes synced" slides away');
      });
    });

    test('losing the network again while syncing shows offline, not "synced"', () {
      fakeAsync((async) {
        final pending = Completer<void>();
        final container = ProviderContainer(
          overrides: [pendingWritesWaiterProvider.overrideWithValue(() => pending.future)],
        );
        addTearDown(container.dispose);
        final sub = container.listen(syncStatusProvider, (_, _) {});
        addTearDown(sub.close);

        net.debugSetOnline(false);
        async.flushMicrotasks();
        net.debugSetOnline(true);
        async.flushMicrotasks();
        expect(sub.read(), SyncStatus.syncing);

        net.debugSetOnline(false);
        async.flushMicrotasks();
        pending.complete();
        async.flushMicrotasks();
        expect(sub.read(), SyncStatus.offline);
      });
    });

    test('the pill gives up waiting after the sync timeout', () {
      fakeAsync((async) {
        final container = ProviderContainer(
          overrides: [pendingWritesWaiterProvider.overrideWithValue(() => Completer<void>().future)],
        );
        addTearDown(container.dispose);
        final sub = container.listen(syncStatusProvider, (_, _) {});
        addTearDown(sub.close);

        net.debugSetOnline(false);
        async.flushMicrotasks();
        net.debugSetOnline(true);
        async.elapse(const Duration(seconds: 61));
        expect(sub.read(), SyncStatus.synced);
      });
    });
  });

  group('offline saves', () {
    test('server-only checks refuse right away offline (no endless spinner)', () async {
      net.debugSetOnline(false);
      final client = FirebaseClient();
      await expectLater(
        client.getDocument('trial_claims/+8801700000000', fromServer: true),
        throwsA(isA<FirebaseClientException>().having((e) => e.message, 'message', AppStrings.errNeedsInternet)),
      );
      await expectLater(
        client.getCollection('users', fromServer: true),
        throwsA(isA<FirebaseClientException>().having((e) => e.code, 'code', 'unavailable')),
      );
    });
  });
}
