import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter/foundation.dart';

import '../constants/app_durations.dart';
import '../constants/app_strings.dart';
import 'connectivity_service.dart';
import 'firebase_client_exception.dart';

final firebaseClientProvider = Provider<FirebaseClient>((ref) => FirebaseClient());

enum FirestoreOp {
  isEqualTo,
  isNotEqualTo,
  isLessThan,
  isLessThanOrEqualTo,
  isGreaterThan,
  isGreaterThanOrEqualTo,
  arrayContains,
  whereIn,
}

/// One `.where()` clause, so repositories compose queries without
/// importing `cloud_firestore` query types.
class FirestoreFilter {
  final String field;
  final FirestoreOp op;
  final dynamic value;
  const FirestoreFilter(this.field, this.op, this.value);
}

/// Firestore wrapper (same shape as SalesysX's `FirebaseClient`). Every
/// repository goes through here instead of `FirebaseFirestore.instance`.
///
/// Offline-friendly writes: Firestore applies a write to its local cache
/// instantly but only completes the Future when the server acknowledges
/// it. A shop with patchy internet must still be able to sell, so writes
/// stop waiting after [AppDurations.offlineWriteTimeout] — the data is
/// already on the device and syncs automatically when back online.
class FirebaseClient {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Generates a document id locally (works offline).
  String newId(String collectionPath) => _db.collection(collectionPath).doc().id;

  // ---- single document ----

  /// [fromServer] skips the offline cache — for checks that must be
  /// current (e.g. "was a free trial already used?").
  Future<Map<String, dynamic>?> getDocument(String path, {bool fromServer = false}) async {
    if (fromServer) _requireOnline();
    try {
      final snap = await _db.doc(path).get(fromServer ? const GetOptions(source: Source.server) : null);
      if (!snap.exists || snap.data() == null) return null;
      return {...snap.data()!, 'id': snap.id};
    } on FirebaseException catch (e) {
      throw FirebaseClientException.fromFirebaseException(e);
    }
  }

  /// Creates a document with a locally generated id and returns that id.
  Future<String> addDocument(String collectionPath, Map<String, dynamic> data) async {
    final ref = _db.collection(collectionPath).doc();
    await _write(ref.set(data));
    return ref.id;
  }

  Future<void> setDocument(String path, Map<String, dynamic> data, {bool merge = false, bool waitForServer = false}) {
    return _write(_db.doc(path).set(data, SetOptions(merge: merge)), waitForServer: waitForServer);
  }

  Future<void> updateDocument(String path, Map<String, dynamic> data, {bool waitForServer = false}) {
    return _write(_db.doc(path).update(data), waitForServer: waitForServer);
  }

  Future<void> deleteDocument(String path) {
    return _write(_db.doc(path).delete());
  }

  // ---- queries ----

  Future<List<Map<String, dynamic>>> getCollection(
    String collectionPath, {
    List<FirestoreFilter> filters = const [],
    String? orderBy,
    bool descending = false,
    int? limit,
    bool fromServer = false,
  }) async {
    if (fromServer) _requireOnline();
    try {
      final query = _buildQuery(
        _db.collection(collectionPath),
        filters: filters,
        orderBy: orderBy,
        descending: descending,
        limit: limit,
      );
      final snap = await query.get(fromServer ? const GetOptions(source: Source.server) : null);
      return [for (final doc in snap.docs) {...doc.data(), 'id': doc.id}];
    } on FirebaseException catch (e) {
      throw FirebaseClientException.fromFirebaseException(e);
    }
  }

  // ---- realtime streams ----

  /// [waitForServerIfMissing]: don't report "missing" until the server
  /// confirms it — on a fresh install the empty offline cache would
  /// otherwise say an existing account has no profile.
  Stream<Map<String, dynamic>?> streamDocument(String path, {bool waitForServerIfMissing = false}) {
    return _db
        .doc(path)
        .snapshots(includeMetadataChanges: waitForServerIfMissing)
        .where((snap) => !waitForServerIfMissing || snap.exists || !snap.metadata.isFromCache)
        .map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return {...snap.data()!, 'id': snap.id};
    }).handleError(_mapStreamError);
  }

  Stream<List<Map<String, dynamic>>> streamCollection(
    String collectionPath, {
    List<FirestoreFilter> filters = const [],
    String? orderBy,
    bool descending = false,
    int? limit,
  }) {
    final query = _buildQuery(
      _db.collection(collectionPath),
      filters: filters,
      orderBy: orderBy,
      descending: descending,
      limit: limit,
    );
    return query.snapshots().map((snap) {
      return [for (final doc in snap.docs) {...doc.data(), 'id': doc.id}];
    }).handleError(_mapStreamError);
  }

  // ---- atomic helpers ----

  /// `FieldValue.increment` passthrough — for stock and customer totals,
  /// without a read-modify-write race (and works offline).
  dynamic increment(num delta) => FieldValue.increment(delta);

  /// Appends [values] to an array field (e.g. a payment log).
  dynamic arrayUnion(List<Object?> values) => FieldValue.arrayUnion(values);

  /// The server's clock — never the device's.
  dynamic serverTimestamp() => FieldValue.serverTimestamp();

  /// Groups several writes into one atomic commit — e.g. saving a sale,
  /// reducing stock for every item and updating the customer's totals.
  ///
  /// [waitForServer]: wait for the server to accept the write (and surface
  /// a rules rejection) instead of returning after the offline timeout —
  /// for registration, the free trial and adding employees.
  Future<void> runBatch(void Function(FirebaseBatchScope batch) build, {bool waitForServer = false}) async {
    final batch = _db.batch();
    build(FirebaseBatchScope._(batch, _db));
    await _write(batch.commit(), waitForServer: waitForServer);
  }

  // ---- internals ----

  /// How writes behave on and off line:
  ///  * offline — the change is already in the local cache, so don't wait
  ///    at all: the UI moves on instantly and Firestore sends it when the
  ///    network is back;
  ///  * online — wait for the server, but at most
  ///    [AppDurations.offlineWriteTimeout] (a weak connection mustn't hang
  ///    the till);
  ///  * [waitForServer] (create account, start trial, payments, staff) —
  ///    these need the server's answer: refuse right away when offline,
  ///    and give up after [AppDurations.serverWriteTimeout].
  Future<void> _write(Future<void> write, {bool waitForServer = false}) async {
    try {
      if (waitForServer) {
        if (!ConnectivityService.instance.isOnline) {
          // Firestore has already queued it locally; it will still be sent
          // later, and the rules decide then. Tell the user now.
          unawaited(write.then((_) {}, onError: (Object e) => debugPrint('Queued write failed later: $e')));
          throw const FirebaseClientException(AppStrings.errNeedsInternet, code: 'offline');
        }
        await write.timeout(
          AppDurations.serverWriteTimeout,
          onTimeout: () => throw const FirebaseClientException(AppStrings.errTimeout, code: 'deadline-exceeded'),
        );
        return;
      }
      if (!ConnectivityService.instance.isOnline) {
        unawaited(write.then((_) {}, onError: (Object e) => debugPrint('Offline write rejected on sync: $e')));
        return;
      }
      await write.timeout(AppDurations.offlineWriteTimeout, onTimeout: () {});
    } on FirebaseException catch (e) {
      throw FirebaseClientException.fromFirebaseException(e);
    }
  }

  /// Server-only reads (e.g. "is this email free?") can't work offline.
  void _requireOnline() {
    if (!ConnectivityService.instance.isOnline) {
      throw const FirebaseClientException(AppStrings.errNeedsInternet, code: 'unavailable');
    }
  }

  Never _mapStreamError(Object error, StackTrace stack) {
    if (error is FirebaseException) {
      throw FirebaseClientException.fromFirebaseException(error);
    }
    throw error;
  }

  Query<Map<String, dynamic>> _buildQuery(
    Query<Map<String, dynamic>> query, {
    required List<FirestoreFilter> filters,
    String? orderBy,
    bool descending = false,
    int? limit,
  }) {
    for (final f in filters) {
      query = switch (f.op) {
        FirestoreOp.isEqualTo => query.where(f.field, isEqualTo: f.value),
        FirestoreOp.isNotEqualTo => query.where(f.field, isNotEqualTo: f.value),
        FirestoreOp.isLessThan => query.where(f.field, isLessThan: f.value),
        FirestoreOp.isLessThanOrEqualTo => query.where(f.field, isLessThanOrEqualTo: f.value),
        FirestoreOp.isGreaterThan => query.where(f.field, isGreaterThan: f.value),
        FirestoreOp.isGreaterThanOrEqualTo => query.where(f.field, isGreaterThanOrEqualTo: f.value),
        FirestoreOp.arrayContains => query.where(f.field, arrayContains: f.value),
        FirestoreOp.whereIn => query.where(f.field, whereIn: f.value as List<dynamic>),
      };
    }
    if (orderBy != null) query = query.orderBy(orderBy, descending: descending);
    if (limit != null) query = query.limit(limit);
    return query;
  }
}

class FirebaseBatchScope {
  final WriteBatch _batch;
  final FirebaseFirestore _db;
  FirebaseBatchScope._(this._batch, this._db);

  /// Adds a new doc with a client-generated id; returns that id.
  String add(String collectionPath, Map<String, dynamic> data) {
    final ref = _db.collection(collectionPath).doc();
    _batch.set(ref, data);
    return ref.id;
  }

  void set(String path, Map<String, dynamic> data, {bool merge = false}) =>
      _batch.set(_db.doc(path), data, SetOptions(merge: merge));

  void update(String path, Map<String, dynamic> data) => _batch.update(_db.doc(path), data);

  void delete(String path) => _batch.delete(_db.doc(path));
}
