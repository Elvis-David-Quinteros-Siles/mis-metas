import 'dart:convert';
import 'dart:typed_data';

import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/photos.dart';

/// Un PNG de un píxel.
final unPixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/'
  'iZk9HQAAAABJRU5ErkJggg==',
);

class FakePhotos implements PhotosRepository {
  Result<String?, PhotoFailure> picked = const Ok('foto-1');
  final sources = <PhotoSource>[];
  bool online = true;

  @override
  Future<Result<String?, PhotoFailure>> pick(PhotoSource source) async {
    sources.add(source);
    return picked;
  }

  @override
  Future<Result<Uint8List, PhotoFailure>> open(String id) async =>
      online ? Ok(unPixel) : const Err(PhotoFailure.unavailable);
}
