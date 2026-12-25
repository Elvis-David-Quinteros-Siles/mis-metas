import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/key_value_store.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/data/auth_api.dart';
import 'package:mismetas/features/auth/data/auth_interceptor.dart';
import 'package:mismetas/features/auth/data/auth_repository_impl.dart';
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
    );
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
}
