import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/core/jwt_expiry.dart';

String _token({required int exp}) {
  final header = base64Url
      .encode(utf8.encode(jsonEncode({'alg': 'none'})))
      .replaceAll('=', '');
  final payload = base64Url
      .encode(utf8.encode(jsonEncode({'sub': 'a@b.c', 'exp': exp})))
      .replaceAll('=', '');
  return '$header.$payload.sig';
}

void main() {
  test('isJwtExpired is true for past exp', () {
    final now = DateTime.utc(2026, 12, 7, 12);
    final token = _token(exp: now.millisecondsSinceEpoch ~/ 1000 - 60);
    expect(isJwtExpired(token, now: now), isTrue);
  });

  test('isJwtExpired is false for future exp', () {
    final now = DateTime.utc(2026, 12, 7, 12);
    final token = _token(exp: now.millisecondsSinceEpoch ~/ 1000 + 3600);
    expect(isJwtExpired(token, now: now), isFalse);
  });

  test('isJwtExpired is true for malformed tokens', () {
    expect(isJwtExpired(''), isTrue);
    expect(isJwtExpired('not-a-jwt'), isTrue);
    expect(isJwtExpired('a.b'), isTrue);
  });
}
