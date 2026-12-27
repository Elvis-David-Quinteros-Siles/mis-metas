import 'dart:async';

import 'package:dio/dio.dart';
import 'package:mismetas/core/network.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/data/auth_api.dart';
import 'package:mismetas/features/auth/data/auth_tokens.dart';
import 'package:mismetas/features/auth/data/google_tokens.dart';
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
    this._timeZone, {
    this._google,
  });

  final AuthApi _api;
  final AccountApi _account;
  final TokenStore _store;
  final SessionManager _sessions;
  final Future<String> Function() _timeZone;

  /// Abre el selector de Google. Nulo si esta versión no lo tiene.
  final Future<String?> Function()? _google;
  String? _googleToken;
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
  Future<Result<void, AuthFailure>> sendCode(String email) async {
    try {
      await _api.sendCode(email);
      return const Ok(null);
    } on DioException catch (e) {
      return Err(_failureOf(e));
    }
  }

  @override
  Future<Result<void, AuthFailure>> resetPassword(
    String email,
    String code,
    String newPassword,
  ) => _start(() => _api.resetPassword(email, code, newPassword));

  @override
  bool get googleAvailable => _google != null;

  @override
  Future<bool> enteredWithGoogle() => _store.enteredWithGoogle();

  @override
  Future<Result<void, AuthFailure>> enterWithGoogle({String? password}) async {
    try {
      final token = password == null ? await _google!() : _googleToken;
      if (token == null) return const Err(AuthFailure.cancelled);
      _googleToken = token;
      return await _start(
        () async => _api.google(token, await _timeZone(), password),
        withGoogle: true,
      );
    } on GoogleException {
      return const Err(AuthFailure.googleUnavailable);
    }
  }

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
  Future<Result<void, AuthFailure>> deleteAccount(String password) => _delete(
    () => _account.deleteAccount(password),
    refused: AuthFailure.invalidCredentials,
  );

  @override
  Future<Result<void, AuthFailure>> deleteAccountWithGoogle() async {
    try {
      final token = await _google!();
      if (token == null) return const Err(AuthFailure.cancelled);
      return await _delete(
        () => _account.deleteAccountWithGoogle(token),
        refused: AuthFailure.otherGoogleAccount,
      );
    } on GoogleException {
      return const Err(AuthFailure.googleUnavailable);
    }
  }

  Future<Result<void, AuthFailure>> _delete(
    Future<bool> Function() request, {
    required AuthFailure refused,
  }) async {
    try {
      if (!await request()) return Err(refused);
      await _store.clear();
      return const Ok(null);
    } on DioException catch (e) {
      return Err(_failureOf(e));
    } on GraphQlException {
      return const Err(AuthFailure.unexpected);
    }
  }

  Future<Result<void, AuthFailure>> _start(
    Future<AuthTokens> Function() request, {
    bool withGoogle = false,
  }) async {
    try {
      await _store.save(await request());
      await _store.saveEntry(withGoogle: withGoogle);
      _googleToken = null;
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
      'LINK_REQUIRED' => AuthFailure.linkRequired,
      'GOOGLE_REJECTED' ||
      'GOOGLE_UNAVAILABLE' => AuthFailure.googleUnavailable,
      'CODE_INVALID' => AuthFailure.codeInvalid,
      'MAIL_UNAVAILABLE' => AuthFailure.mailUnavailable,
      'RATE_LIMITED' => AuthFailure.rateLimited,
      _ => e.isOffline ? AuthFailure.offline : AuthFailure.unexpected,
    };
  }
}
