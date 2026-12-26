import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef Handler = Future<(int, Object?)> Function(RequestOptions request);

/// Servidor de mentira: responde según la ruta y recuerda lo que recibió.
class FakeHttp implements HttpClientAdapter {
  final Map<String, Handler> routes = {};
  final List<RequestOptions> requests = [];
  bool offline = false;

  Iterable<RequestOptions> to(String path) =>
      requests.where((r) => r.path == path);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'sin conexión',
      );
    }
    requests.add(options);
    if (options.data is FormData) {
      final parts = await requestStream!.toList();
      options.extra['body'] = [for (final part in parts) ...part];
    }
    final path = routes.containsKey(options.path)
        ? options.path
        : options.path.replaceFirst(RegExp(r'[^/]+$'), '');
    final (status, body) = await routes[path]!(options);
    if (body is Uint8List) return ResponseBody.fromBytes(body, status);
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
