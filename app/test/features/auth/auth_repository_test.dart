import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/key_value_store.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/data/auth_api.dart';
import 'package:mismetas/features/auth/data/auth_interceptor.dart';
import 'package:mismetas/features/auth/data/auth_repository_impl.dart';
import 'package:mismetas/features/auth/data/google_tokens.dart';
import 'package:mismetas/features/auth/data/session_manager.dart';
import 'package:mismetas/features/auth/data/token_store.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';

import '../../support/fake_http.dart';

class MemoryStore implements KeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  late FakeHttp http;
  late MemoryStore storage;
  late DateTime now;
  late Dio secured;
  late SessionManager sessions;
  late AuthRepositoryImpl repository;
  late int issued;
  late Future<String?> Function() google;

  Map<String, Object> tokens() {
    issued++;
    return {
      'accessToken': 'acceso-$issued',
      'accessExpiresAt': now
          .add(const Duration(minutes: 15))
          .toUtc()
          .toIso8601String(),
      'refreshToken': 'renovacion-$issued',
    };
  }

  setUp(() {
    http = FakeHttp();
    storage = MemoryStore();
    now = DateTime.utc(2026, 12, 25, 12);
    issued = 0;
    final public = Dio()..httpClientAdapter = http;
    secured = Dio()..httpClientAdapter = http;
    final store = TokenStore(storage);
    sessions = SessionManager(AuthApi(public), store, () => now);
    secured.interceptors.add(AuthInterceptor(sessions, secured));
    repository = AuthRepositoryImpl(
      AuthApi(public),
      AccountApi(secured),
      store,
      sessions,
      () async => 'America/La_Paz',
      google: () => google(),
    );
    google = () async => 'token-de-google';
    http.routes['/auth/google'] = (_) async => (200, tokens());
    http.routes['/auth/register'] = (_) async => (201, tokens());
    http.routes['/auth/login'] = (_) async => (200, tokens());
    http.routes['/auth/refresh'] = (_) async => (200, tokens());
    http.routes['/auth/logout'] = (_) async => (204, null);
    http.routes['/graphql'] = (r) async =>
        r.headers['Authorization'] == 'Bearer acceso-$issued'
        ? (
            200,
            {
              'data': <String, Object>{'deleteAccount': true},
            },
          )
        : (401, null);
  });

  test('rf01.1 el registro envía la zona horaria y deja la sesión', () async {
    final result = await repository.signUp(
      'ana@ejemplo.com',
      'una clave larga',
    );
    expect(result, isA<Ok<void, AuthFailure>>());
    final body = http.to('/auth/register').single.data as Map;
    expect(body['timeZone'], 'America/La_Paz');
    expect(await repository.hasSession(), isTrue);
  });

  for (final (status, code, failure) in [
    (401, 'INVALID_CREDENTIALS', AuthFailure.invalidCredentials),
    (429, 'RATE_LIMITED', AuthFailure.rateLimited),
    (409, 'EMAIL_TAKEN', AuthFailure.emailTaken),
    (500, 'OTRO', AuthFailure.unexpected),
  ]) {
    test('rf01.2 el error $code se traduce a $failure', () async {
      http.routes['/auth/login'] = (_) async => (status, {'code': code});
      final result = await repository.signIn('ana@ejemplo.com', 'x' * 10);
      expect((result as Err<void, AuthFailure>).failure, failure);
      expect(await repository.hasSession(), isFalse);
    });
  }

  test('rf01 sin internet se informa y no hay sesión', () async {
    http.offline = true;
    final result = await repository.signIn('ana@ejemplo.com', 'x' * 10);
    expect((result as Err<void, AuthFailure>).failure, AuthFailure.offline);
  });

  test('rf01.3 varias peticiones con token vencido renuevan una vez', () async {
    await repository.signIn('ana@ejemplo.com', 'x' * 10);
    now = now.add(const Duration(minutes: 20));

    final answers = await Future.wait([
      for (var i = 0; i < 5; i++) secured.post<Object?>('/graphql'),
    ]);

    expect(answers.map((r) => r.statusCode), everyElement(200));
    expect(http.to('/auth/refresh'), hasLength(1));
  });

  test('rf01.3 si el servidor rechaza el token, renueva y repite', () async {
    await repository.signIn('ana@ejemplo.com', 'x' * 10);
    issued++; // El servidor ya no acepta el token que tiene la app.
    final answers = await Future.wait([
      for (var i = 0; i < 3; i++) secured.post<Object?>('/graphql'),
    ]);
    expect(answers.map((r) => r.statusCode), everyElement(200));
    expect(http.to('/auth/refresh'), hasLength(1));
  });

  test('rf01.4 renovación rechazada: avisa y pide iniciar sesión', () async {
    await repository.signIn('ana@ejemplo.com', 'x' * 10);
    now = now.add(const Duration(minutes: 20));
    http.routes['/auth/refresh'] = (_) async =>
        (401, {'code': 'SESSION_REJECTED'});
    final notice = repository.sessionRejected.first;

    await expectLater(
      secured.post<Object?>('/graphql'),
      throwsA(isA<DioException>()),
    );
    await notice.timeout(const Duration(seconds: 1));
    expect(await repository.hasSession(), isFalse);
  });

  test('rf01.4 sin internet no se pierde la sesión', () async {
    await repository.signIn('ana@ejemplo.com', 'x' * 10);
    now = now.add(const Duration(minutes: 20));
    http.offline = true;
    await expectLater(
      secured.post<Object?>('/graphql'),
      throwsA(isA<DioException>()),
    );
    expect(await repository.hasSession(), isTrue);
  });

  test('rf01.5 cerrar sesión revoca el token en el servidor', () async {
    await repository.signIn('ana@ejemplo.com', 'x' * 10);
    await repository.signOut();
    await pumpEventQueue();
    expect(await repository.hasSession(), isFalse);
    expect(http.to('/auth/logout').single.data, {
      'refreshToken': 'renovacion-1',
    });
    expect(storage.values, isEmpty);
  });

  test('rf01.5 sin internet cierra ya y revoca al reconectar', () async {
    await repository.signIn('ana@ejemplo.com', 'x' * 10);
    http.offline = true;
    await repository.signOut();
    await pumpEventQueue();
    expect(await repository.hasSession(), isFalse);

    http.offline = false;
    await repository.signIn('otra@ejemplo.com', 'x' * 10);
    await pumpEventQueue();
    expect(http.to('/auth/logout').single.data, {
      'refreshToken': 'renovacion-1',
    });
    expect(await repository.hasSession(), isTrue);
  });

  test('rf01.6 borrar la cuenta termina la sesión', () async {
    await repository.signIn('ana@ejemplo.com', 'x' * 10);
    final result = await repository.deleteAccount('x' * 10);
    expect(result, isA<Ok<void, AuthFailure>>());
    expect(storage.values, isEmpty);
  });

  test('rf01.6 con contraseña incorrecta conserva la sesión', () async {
    await repository.signIn('ana@ejemplo.com', 'x' * 10);
    http.routes['/graphql'] = (_) async => (
      200,
      {
        'data': <String, Object>{'deleteAccount': false},
      },
    );
    final result = await repository.deleteAccount('mala');
    expect(
      (result as Err<void, AuthFailure>).failure,
      AuthFailure.invalidCredentials,
    );
    expect(await repository.hasSession(), isTrue);
  });

  test('rf01.8 entrar con Google envía el token y la zona horaria', () async {
    final result = await repository.enterWithGoogle();
    expect(result, isA<Ok<void, AuthFailure>>());
    expect(http.to('/auth/google').single.data, {
      'idToken': 'token-de-google',
      'timeZone': 'America/La_Paz',
    });
    expect(await repository.hasSession(), isTrue);
    expect(await repository.enteredWithGoogle(), isTrue);
  });

  test('rf01.8 cancelar en Google no llama al servidor', () async {
    google = () async => null;
    expect(_failure(await repository.enterWithGoogle()), AuthFailure.cancelled);
    expect(http.to('/auth/google'), isEmpty);
  });

  test('rf01.8 si Google falla en el teléfono, se informa', () async {
    google = () async => throw const GoogleException();
    expect(
      _failure(await repository.enterWithGoogle()),
      AuthFailure.googleUnavailable,
    );
  });

  for (final (status, code, failure) in [
    (401, 'GOOGLE_REJECTED', AuthFailure.googleUnavailable),
    (503, 'GOOGLE_UNAVAILABLE', AuthFailure.googleUnavailable),
    (409, 'LINK_REQUIRED', AuthFailure.linkRequired),
  ]) {
    test('rf01.8 el error $code se traduce a $failure', () async {
      http.routes['/auth/google'] = (_) async => (status, {'code': code});
      expect(_failure(await repository.enterWithGoogle()), failure);
      expect(await repository.hasSession(), isFalse);
      expect(await repository.enteredWithGoogle(), isFalse);
    });
  }

  test('rf01.9 al unir se usa el mismo token, sin elegir otra vez', () async {
    var choices = 0;
    google = () async => 'token-${++choices}';
    http.routes['/auth/google'] = (_) async => (409, {'code': 'LINK_REQUIRED'});
    await repository.enterWithGoogle();
    http.routes['/auth/google'] = (_) async => (200, tokens());

    final result = await repository.enterWithGoogle(password: 'x' * 10);

    expect(result, isA<Ok<void, AuthFailure>>());
    expect(choices, 1);
    expect(http.to('/auth/google').last.data, {
      'idToken': 'token-1',
      'timeZone': 'America/La_Paz',
      'password': 'x' * 10,
    });
  });

  test('rf24.1 pedir un código envía solo el correo', () async {
    http.routes['/auth/password/forgot'] = (_) async => (202, null);
    final result = await repository.sendCode('ana@ejemplo.com');
    expect(result, isA<Ok<void, AuthFailure>>());
    expect(http.to('/auth/password/forgot').single.data, {
      'email': 'ana@ejemplo.com',
    });
  });

  test('rf24.3 cambiar la contraseña deja la sesión iniciada', () async {
    http.routes['/auth/password/reset'] = (_) async => (200, tokens());
    await repository.resetPassword('ana@ejemplo.com', '482913', 'x' * 10);
    expect(http.to('/auth/password/reset').single.data, {
      'email': 'ana@ejemplo.com',
      'code': '482913',
      'password': 'x' * 10,
    });
    expect(await repository.hasSession(), isTrue);
    expect(await repository.enteredWithGoogle(), isFalse);
  });

  for (final (status, code, failure) in [
    (400, 'CODE_INVALID', AuthFailure.codeInvalid),
    (503, 'MAIL_UNAVAILABLE', AuthFailure.mailUnavailable),
  ]) {
    test('rf24 el error $code se traduce a $failure', () async {
      http.routes['/auth/password/forgot'] = (_) async =>
          (status, {'code': code});
      expect(_failure(await repository.sendCode('ana@ejemplo.com')), failure);
    });
  }

  test('s41 cuenta la última forma de entrar', () async {
    await repository.enterWithGoogle();
    await repository.signIn('ana@ejemplo.com', 'x' * 10);
    expect(await repository.enteredWithGoogle(), isFalse);
  });

  test('rf01.10 borrar confirmando con Google termina la sesión', () async {
    await repository.enterWithGoogle();
    final result = await repository.deleteAccountWithGoogle();
    expect(result, isA<Ok<void, AuthFailure>>());
    final body = http.to('/graphql').single.data as Map;
    expect(body['variables'], {'googleToken': 'token-de-google'});
    expect(storage.values, isEmpty);
  });

  test('rf01.10 con otra cuenta de Google no se borra nada', () async {
    await repository.enterWithGoogle();
    http.routes['/graphql'] = (_) async => (
      200,
      {
        'data': <String, Object>{'deleteAccount': false},
      },
    );
    expect(
      _failure(await repository.deleteAccountWithGoogle()),
      AuthFailure.otherGoogleAccount,
    );
    google = () async => null;
    expect(
      _failure(await repository.deleteAccountWithGoogle()),
      AuthFailure.cancelled,
    );
    expect(await repository.hasSession(), isTrue);
  });
}

AuthFailure _failure(Result<void, AuthFailure> result) =>
    (result as Err<void, AuthFailure>).failure;
