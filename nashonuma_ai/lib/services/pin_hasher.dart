import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Password hashing for the app PIN: PBKDF2 with HMAC-SHA256.
///
/// A 4-digit PIN has only 10,000 possibilities, so the hash alone cannot make
/// it strong. The salt stops precomputed tables, the iteration count slows each
/// guess, and [AppLockService] limits how fast guesses can be made in the app.
abstract final class PinHasher {
  /// Iterations for new PINs. Stored next to the hash so it can be raised later.
  static const defaultIterations = 50000;
  static const saltLength = 16;

  /// PBKDF2-HMAC-SHA256 with a 32-byte output (one block).
  static Uint8List pbkdf2(List<int> password, List<int> salt, int iterations) {
    final hmac = Hmac(sha256, password);
    // U1 = HMAC(P, S || INT(1))
    var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = Uint8List.fromList(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return result;
  }

  static Uint8List hashPin(String pin, List<int> salt, int iterations) =>
      pbkdf2(utf8.encode(pin), salt, iterations);

  static Uint8List newSalt([Random? random]) {
    final r = random ?? Random.secure();
    return Uint8List.fromList(List.generate(saltLength, (_) => r.nextInt(256)));
  }

  /// Compares without stopping at the first difference, so timing reveals nothing.
  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
