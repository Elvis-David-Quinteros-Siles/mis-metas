import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/photo_files.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/photos.dart';

class PhotosRepositoryImpl implements PhotosRepository {
  const PhotosRepositoryImpl(
    this._db,
    this._files,
    this._dio, {
    required this._pick,
    required this._newId,
  });

  final AppDatabase _db;
  final PhotoFiles _files;
  final Dio _dio;
  final Future<Uint8List?> Function(PhotoSource source) _pick;
  final String Function() _newId;

  @override
  Future<Result<String?, PhotoFailure>> pick(PhotoSource source) async {
    try {
      final photo = await _pick(source);
      if (photo == null) return const Ok(null);
      // Buen momento para borrar las que ya no usa ninguna meta.
      final photoId = _db.goals.photoId;
      final used = await (_db.selectOnly(
        _db.goals,
      )..addColumns([photoId])).map((row) => row.read(photoId)).get();
      await _files.keepOnly({...used.nonNulls});
      final id = _newId();
      await _files.write(id, photo);
      return Ok(id);
    } on Exception {
      return const Err(PhotoFailure.unusable);
    }
  }

  @override
  Future<Result<Uint8List, PhotoFailure>> open(String id) async {
    try {
      if (await _files.read(id) case final photo?) return Ok(photo);
      final owner = await _db.readState(StateKey.owner);
      final response = await _dio.get<List<int>>(
        '/media/$id',
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(minutes: 1),
        ),
      );
      final photo = Uint8List.fromList(response.data!);
      // Si se cerró la sesión mientras tanto, no queda en el teléfono.
      if (owner != null && await _db.readState(StateKey.owner) == owner) {
        await _files.write(id, photo);
      }
      return Ok(photo);
    } on Exception {
      return const Err(PhotoFailure.unavailable);
    }
  }
}
