import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Result of hashing a password — exactly what is stored in Firestore.
/// The plain password is never stored or logged.
class PasswordHash {
  final String hash; // base64
  final String salt; // base64
  final int iterations;
  final String algorithm;

  const PasswordHash({
    required this.hash,
    required this.salt,
    required this.iterations,
    this.algorithm = PasswordHasher.algorithm,
  });

  Map<String, dynamic> toMap() => {
        'passwordHash': hash,
        'passwordSalt': salt,
        'passwordIterations': iterations,
        'passwordAlgorithm': algorithm,
      };
}

/// PBKDF2-HMAC-SHA256 with a random 16-byte salt per employee.
///
/// The app has no Firebase Authentication, so employee credentials live in
/// Firestore. Storing a slow salted hash (instead of the password) means a
/// leaked document doesn't reveal the password, and identical passwords
/// produce different hashes. Hashing runs in a background isolate so the
/// UI never janks.
class PasswordHasher {
  PasswordHasher._();

  static const String algorithm = 'pbkdf2-sha256';
  static const int defaultIterations = 60000;
  static const int _keyLength = 32;
  static const int _saltLength = 16;

  static Future<PasswordHash> hash(String password, {int iterations = defaultIterations}) async {
    final rnd = Random.secure();
    final salt = List<int>.generate(_saltLength, (_) => rnd.nextInt(256));
    final key = await _derive(utf8.encode(password), salt, iterations, _keyLength);
    return PasswordHash(
      hash: base64Encode(key),
      salt: base64Encode(salt),
      iterations: iterations,
    );
  }

  /// Checks [password] against a stored hash (for a future employee
  /// sign-in / PIN screen). Constant-time comparison.
  static Future<bool> verify({
    required String password,
    required String storedHash,
    required String storedSalt,
    required int iterations,
  }) async {
    final salt = base64Decode(storedSalt);
    final expected = base64Decode(storedHash);
    final key = await _derive(utf8.encode(password), salt, iterations, expected.length);
    if (key.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < key.length; i++) {
      diff |= key[i] ^ expected[i];
    }
    return diff == 0;
  }

  /// Runs PBKDF2 in a background isolate. Kept in its own function so the
  /// closure only captures plain lists/ints.
  static Future<List<int>> _derive(List<int> password, List<int> salt, int iterations, int keyLength) {
    return Isolate.run(() => _pbkdf2(password, salt, iterations, keyLength));
  }

  static List<int> _pbkdf2(List<int> password, List<int> salt, int iterations, int keyLength) {
    final hmac = Hmac(sha256, password);
    final blocks = (keyLength / 32).ceil();
    final out = <int>[];
    for (var i = 1; i <= blocks; i++) {
      final blockIndex = [(i >> 24) & 0xff, (i >> 16) & 0xff, (i >> 8) & 0xff, i & 0xff];
      var u = hmac.convert([...salt, ...blockIndex]).bytes;
      final t = List<int>.from(u);
      for (var j = 1; j < iterations; j++) {
        u = hmac.convert(u).bytes;
        for (var k = 0; k < t.length; k++) {
          t[k] ^= u[k];
        }
      }
      out.addAll(t);
    }
    return out.sublist(0, keyLength);
  }
}
