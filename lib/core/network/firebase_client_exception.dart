import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/app_strings.dart';

/// Every FirebaseException a repository can hit, mapped to a message safe
/// to show in a snackbar.
class FirebaseClientException implements Exception {
  final String message;
  final String? code;

  const FirebaseClientException(this.message, {this.code});

  factory FirebaseClientException.fromFirebaseException(FirebaseException e) {
    final message = switch (e.code) {
      'permission-denied' => AppStrings.errPermission,
      'unavailable' => AppStrings.errUnavailable,
      'not-found' => AppStrings.errNotFound,
      'already-exists' => AppStrings.errAlreadyExists,
      'deadline-exceeded' => AppStrings.errTimeout,
      'resource-exhausted' => AppStrings.errTooMany,
      'failed-precondition' => AppStrings.errIndex,
      _ => e.message ?? AppStrings.errGeneric,
    };
    return FirebaseClientException(message, code: e.code);
  }

  @override
  String toString() => 'FirebaseClientException: $message (code: $code)';
}
