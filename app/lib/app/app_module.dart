import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:injectable/injectable.dart';
import 'package:mismetas/core/key_value_store.dart';
import 'package:mismetas/features/auth/data/auth_api.dart';
import 'package:mismetas/features/auth/data/auth_interceptor.dart';
import 'package:mismetas/features/auth/data/auth_repository_impl.dart';
import 'package:mismetas/features/auth/data/session_manager.dart';
import 'package:mismetas/features/auth/data/token_store.dart';
import 'package:mismetas/features/auth/domain/auth_repository.dart';
import 'package:mismetas/features/auth/domain/auth_use_cases.dart';
import 'package:mismetas/features/auth/presentation/auth_bloc.dart';

const _apiUrl = String.fromEnvironment(
  'MISMETAS_API_URL',
  defaultValue: 'http://localhost:8080',
);

Dio _newDio() => Dio(
  BaseOptions(
    baseUrl: _apiUrl,
    contentType: Headers.jsonContentType,
    connectTimeout: const Duration(seconds: 10),
    sendTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ),
);

@module
abstract class AppModule {
  @lazySingleton
  KeyValueStore get store => const SecureKeyValueStore(FlutterSecureStorage());

  @lazySingleton
  TokenStore tokenStore(KeyValueStore store) => TokenStore(store);

  @lazySingleton
  AuthApi get authApi => AuthApi(_newDio());

  @lazySingleton
  SessionManager sessions(AuthApi api, TokenStore store) =>
      SessionManager(api, store, DateTime.now);

  /// Cliente con la sesión iniciada.
  @lazySingleton
  Dio securedDio(SessionManager sessions) {
    final dio = _newDio();
    dio.interceptors.add(AuthInterceptor(sessions, dio));
    return dio;
  }

  @lazySingleton
  AuthRepository authRepository(
    AuthApi api,
    Dio secured,
    TokenStore store,
    SessionManager sessions,
  ) => AuthRepositoryImpl(
    api,
    AccountApi(secured),
    store,
    sessions,
    () async => (await FlutterTimezone.getLocalTimezone()).identifier,
  );

  @lazySingleton
  AuthUseCases authUseCases(AuthRepository repository) =>
      AuthUseCases(repository);

  @injectable
  AuthBloc authBloc(AuthUseCases auth) => AuthBloc(auth);
}
