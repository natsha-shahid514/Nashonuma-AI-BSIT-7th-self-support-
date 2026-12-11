import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nashonuma_ai/services/pin_hasher.dart';

String _hex(List<int> bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  // Published PBKDF2-HMAC-SHA256 test vectors (RFC 7914 style, P="password", S="salt").
  test('matches PBKDF2-HMAC-SHA256 reference vectors', () {
    List<int> run(int c) => PinHasher.pbkdf2(utf8.encode('password'), utf8.encode('salt'), c);
    expect(_hex(run(1)), '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b');
    expect(_hex(run(2)), 'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43');
    expect(_hex(run(4096)), 'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a');
  });

  test('different salts give different hashes for the same PIN', () {
    final a = PinHasher.hashPin('2580', PinHasher.newSalt(), 100);
    final b = PinHasher.hashPin('2580', PinHasher.newSalt(), 100);
    expect(_hex(a), isNot(_hex(b)));
    expect(PinHasher.newSalt(), hasLength(PinHasher.saltLength));
  });

  test('constant-time comparison', () {
    expect(PinHasher.constantTimeEquals([1, 2, 3], [1, 2, 3]), isTrue);
    expect(PinHasher.constantTimeEquals([1, 2, 3], [1, 2, 4]), isFalse);
    expect(PinHasher.constantTimeEquals([1, 2], [1, 2, 3]), isFalse);
  });
}
