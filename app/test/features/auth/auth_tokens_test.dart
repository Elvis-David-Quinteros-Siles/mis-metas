import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/auth/data/auth_tokens.dart';

void main() {
  test('s11 lee la cuenta del token de acceso', () {
    final claims = base64Url
        .encode(utf8.encode('{"sub":"0190-ana","exp":1}'))
        .replaceAll('=', '');
    final tokens = AuthTokens(
      access: 'cabecera.$claims.firma',
      accessExpiresAt: DateTime(2026, 12, 25),
      refresh: 'renovacion',
    );
    expect(tokens.userId, '0190-ana');
  });
}
