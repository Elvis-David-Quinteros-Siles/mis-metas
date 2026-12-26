import 'package:dio/dio.dart';

/// El servidor recibió la petición y no pudo cumplirla.
class GraphQlException implements Exception {
  const GraphQlException(this.classification);

  final String? classification;

  /// La petición está mal: repetirla dará lo mismo.
  bool get isBadRequest => const {
    'BAD_REQUEST',
    'ValidationError',
    'InvalidSyntax',
  }.contains(classification);
}

extension GraphQl on Dio {
  /// Devuelve `data`. Los errores de negocio vienen dentro, como `UserError`.
  Future<Map<String, dynamic>> graphQl(
    String document, [
    Map<String, Object?> variables = const {},
    Duration? limit,
  ]) async {
    final response = await post<Map<String, dynamic>>(
      '/graphql',
      data: {'query': document, 'variables': variables},
      options: Options(receiveTimeout: limit),
    );
    final body = response.data!;
    if (body['errors'] case [final Map<String, dynamic> error, ...]) {
      final extensions = error['extensions'] as Map<String, dynamic>?;
      throw GraphQlException(extensions?['classification'] as String?);
    }
    return body['data'] as Map<String, dynamic>;
  }
}

extension Connectivity on DioException {
  bool get isOffline => switch (type) {
    DioExceptionType.connectionError ||
    DioExceptionType.connectionTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.sendTimeout => true,
    _ => false,
  };
}
