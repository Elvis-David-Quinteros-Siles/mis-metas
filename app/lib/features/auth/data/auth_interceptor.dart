import 'package:dio/dio.dart';
import 'package:mismetas/features/auth/data/session_manager.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._sessions, this._dio);

  static const _retried = 'auth.retried';

  final SessionManager _sessions;
  final Dio _dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final refused = options.extra[_retried] as String?;
      final token = await _sessions.accessToken(refused: refused);
      options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    } on DioException catch (e) {
      handler.reject(e.copyWith(requestOptions: options));
    } on SessionEndedException catch (e) {
      handler.reject(DioException(requestOptions: options, error: e));
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final canRetry =
        err.response?.statusCode == 401 && !options.extra.containsKey(_retried);
    if (!canRetry) return handler.next(err);
    final header = options.headers['Authorization'] as String?;
    options.extra[_retried] = header?.replaceFirst('Bearer ', '') ?? '';
    // Un archivo ya enviado no se puede leer otra vez: se copia.
    if (options.data case final FormData form) options.data = form.clone();
    try {
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
