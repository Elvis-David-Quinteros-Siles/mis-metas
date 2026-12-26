import 'dart:typed_data';

import 'package:mismetas/core/result.dart';

enum PhotoSource { gallery, camera }

enum PhotoFailure {
  /// El archivo elegido no se pudo usar.
  unusable,

  /// Todavía no está en este teléfono y no se pudo descargar.
  unavailable,
}

/// Fotos de las metas. Cada una se conoce por un id.
abstract interface class PhotosRepository {
  /// Guarda la foto elegida en el teléfono, ya reducida y sin metadatos. Da
  /// nulo si la persona no eligió ninguna.
  Future<Result<String?, PhotoFailure>> pick(PhotoSource source);

  /// La busca en el teléfono y, si no está, en el servidor.
  Future<Result<Uint8List, PhotoFailure>> open(String id);
}

class PhotoUseCases {
  const PhotoUseCases(this._repository);

  final PhotosRepository _repository;

  Future<Result<String?, PhotoFailure>> pick(PhotoSource source) =>
      _repository.pick(source);

  Future<Result<Uint8List, PhotoFailure>> open(String id) =>
      _repository.open(id);
}
