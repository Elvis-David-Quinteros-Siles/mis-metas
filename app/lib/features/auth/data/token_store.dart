import 'dart:convert';

import 'package:mismetas/core/key_value_store.dart';
import 'package:mismetas/features/auth/data/auth_tokens.dart';

class TokenStore {
  TokenStore(this._store);

  static const _tokens = 'auth.tokens';
  static const _google = 'auth.google';
  static const _revocations = 'auth.pending_revocations';

  final KeyValueStore _store;

  Future<AuthTokens?> read() async {
    final text = await _store.read(_tokens);
    return text == null
        ? null
        : AuthTokens.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  Future<void> save(AuthTokens tokens) =>
      _store.write(_tokens, jsonEncode(tokens.toJson()));

  Future<void> clear() async {
    await _store.delete(_tokens);
    await _store.delete(_google);
  }

  /// La última forma de entrar en este teléfono (S-41).
  Future<bool> enteredWithGoogle() async => await _store.read(_google) != null;

  Future<void> saveEntry({required bool withGoogle}) =>
      withGoogle ? _store.write(_google, 'true') : _store.delete(_google);

  /// Tokens de sesiones ya cerradas en el teléfono y todavía no en el servidor.
  Future<List<String>> pendingRevocations() async {
    final text = await _store.read(_revocations);
    return text == null ? [] : (jsonDecode(text) as List).cast<String>();
  }

  Future<void> savePendingRevocations(List<String> tokens) => tokens.isEmpty
      ? _store.delete(_revocations)
      : _store.write(_revocations, jsonEncode(tokens));
}
