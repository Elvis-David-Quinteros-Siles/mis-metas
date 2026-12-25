import 'dart:async';

import 'package:dio/dio.dart';
import 'package:mismetas/features/auth/data/auth_api.dart';
import 'package:mismetas/features/auth/data/auth_tokens.dart';
import 'package:mismetas/features/auth/data/token_store.dart';

class SessionEndedException implements Exception {
  const SessionEndedException();
}

/// Entrega un token de acceso vigente. Todas las peticiones comparten una sola
/// renovación (RF-01.3).
class SessionManager {
  SessionManager(this._api, this._store, this._now);

  static const _margin = Duration(seconds: 30);

  final AuthApi _api;
  final TokenStore _store;
  final DateTime Function() _now;
  final _rejected = StreamController<void>.broadcast();
  Future<AuthTokens>? _refreshing;

  Stream<void> get rejected => _rejected.stream;

  /// [refused] es un token que el servidor acaba de rechazar.
  Future<String> accessToken({String? refused}) async {
    if (_refreshing case final pending?) return (await pending).access;
    final tokens = await _store.read();
    if (_refreshing case final pending?) return (await pending).access;
    if (tokens == null) throw const SessionEndedException();
    final valid = _now().isBefore(tokens.accessExpiresAt.subtract(_margin));
    if (valid && tokens.access != refused) return tokens.access;
    final refreshing = _refreshing = _refresh(tokens);
    try {
      return (await refreshing).access;
    } finally {
      _refreshing = null;
    }
  }

  Future<AuthTokens> _refresh(AuthTokens current) async {
    try {
      final next = await _api.refresh(current.refresh);
      // Si se cerró la sesión mientras tanto, no se vuelve a abrir.
      if ((await _store.read())?.refresh != current.refresh) {
        throw const SessionEndedException();
      }
      await _store.save(next);
      return next;
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) rethrow;
      await _store.clear();
      _rejected.add(null);
      throw const SessionEndedException();
    }
  }
}
