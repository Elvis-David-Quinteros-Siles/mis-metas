import 'dart:async';

import 'package:dio/dio.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/data/auth_api.dart';
import 'package:mismetas/features/auth/data/auth_tokens.dart';
import 'package:mismetas/features/auth/data/session_manager.dart';
import 'package:mismetas/features/auth/data/token_store.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';
import 'package:mismetas/features/auth/domain/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(
    this._api,
    this._account,
    this._store,
    this._sessions,
    this._timeZone,
  );

  final AuthApi _api;
  final AccountApi _account;
  final TokenStore _store;
  final SessionManager _sessions;
  final Future<String> Function() _timeZone;
  Future<void>? _revoking;

  @override
  Stream<void> get sessionRejected => _sessions.rejected;

  @override
  Future<bool> hasSession() async {
    unawaited(_revokePending());
    return await _store.read() != null;
  }

  @override
  Future<String?> userId() async => (await _store.read())?.userId;

  @override
  Future<Result<void, AuthFailure>> signUp(String email, String password) =>
      _start(() async => _api.register(email, password, await _timeZone()));

  @override
  Future<Result<void, AuthFailure>> signIn(String email, String password) =>
      _start(() => _api.login(email, password));

  @override
  Future<void> signOut() async {
    final tokens = await _store.read();
    if (tokens == null) return;
    await _store.savePendingRevocations([
      ...await _store.pendingRevocations(),
      tokens.refresh,
    ]);
    await _store.clear();
    unawaited(_revokePending());
  }

  @override
  Future<Result<void, AuthFailure>> deleteAccount(String password) async {
    try {
      if (!await _account.deleteAccount(password)) {
        return const Err(AuthFailure.invalidCredentials);
      }
      await _store.clear();
      return const Ok(null);
    } on DioException catch (e) {
      return Err(_failureOf(e));
    }
  }

  Future<Result<void, AuthFailure>> _start(
    Future<AuthTokens> Function() request,
  ) async {
    try {
      await _store.save(await request());
    } on DioException catch (e) {
      return Err(_failureOf(e));
    }
    unawaited(_revokePending());
    return const Ok(null);
  }

  Future<void> _revokePending() =>
      _revoking ??= _sendRevocations().whenComplete(() => _revoking = null);

  Future<void> _sendRevocations() async {
    for (final token in await _store.pendingRevocations()) {
      try {
        await _api.logout(token);
      } on DioException {
        return; // Se intentará en la próxima conexión.
      }
      final rest = await _store.pendingRevocations();
      await _store.savePendingRevocations(rest..remove(token));
    }
  }

  static AuthFailure _failureOf(DioException e) {
    final body = e.response?.data;
    return switch (body is Map ? body['code'] : null) {
      'INVALID_CREDENTIALS' => AuthFailure.invalidCredentials,
      'INVALID_EMAIL' => AuthFailure.invalidEmail,
      'INVALID_PASSWORD' => AuthFailure.invalidPassword,
      'EMAIL_TAKEN' => AuthFailure.emailTaken,
      'RATE_LIMITED' => AuthFailure.rateLimited,
      _ => switch (e.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.sendTimeout => AuthFailure.offline,
        _ => AuthFailure.unexpected,
      },
    };
  }
}
