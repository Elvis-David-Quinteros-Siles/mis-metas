import 'package:dio/dio.dart';
import 'package:mismetas/features/auth/data/auth_tokens.dart';

/// Rutas públicas de `/auth`.
class AuthApi {
  AuthApi(this._dio);

  final Dio _dio;

  Future<AuthTokens> register(String email, String password, String timeZone) =>
      _tokens('/auth/register', {
        'email': email,
        'password': password,
        'timeZone': timeZone,
      });

  Future<AuthTokens> login(String email, String password) =>
      _tokens('/auth/login', {'email': email, 'password': password});

  Future<AuthTokens> refresh(String refreshToken) =>
      _tokens('/auth/refresh', {'refreshToken': refreshToken});

  Future<void> logout(String refreshToken) =>
      _dio.post<void>('/auth/logout', data: {'refreshToken': refreshToken});

  Future<AuthTokens> _tokens(String path, Map<String, String> body) async {
    final response = await _dio.post<Map<String, dynamic>>(path, data: body);
    return AuthTokens.fromJson(response.data!);
  }
}

/// Operaciones sobre la cuenta, con la sesión iniciada.
class AccountApi {
  AccountApi(this._dio);

  final Dio _dio;

  Future<bool> deleteAccount(String password) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/graphql',
      data: {
        'query': r'mutation($password: String!) { deleteAccount(password: $password) }',
        'variables': {'password': password},
      },
    );
    final data = response.data!['data'] as Map<String, dynamic>;
    return data['deleteAccount'] as bool;
  }
}
