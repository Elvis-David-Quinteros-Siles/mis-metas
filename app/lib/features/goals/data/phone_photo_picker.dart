import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mismetas/features/goals/domain/photos.dart';

/// Lado más largo de una foto guardada (RF-07.2).
const _maxSide = 1600;

/// Abre la galería o la cámara. Da un JPEG reducido, derecho y sin metadatos, o
/// nulo si no se eligió nada.
Future<Uint8List?> pickPhonePhoto(PhotoSource source) async {
  // Sin pedirle que la reduzca: dejaría otra copia, con la ubicación.
  final picked = await ImagePicker().pickImage(
    source: switch (source) {
      PhotoSource.gallery => ImageSource.gallery,
      PhotoSource.camera => ImageSource.camera,
    },
    requestFullMetadata: false,
  );
  if (picked == null) return null;
  try {
    final (:side, :sample) = reductionOf(await _sizeOf(picked.path));
    final photo = await FlutterImageCompress.compressWithFile(
      picked.path,
      minWidth: side,
      minHeight: side,
      inSampleSize: sample,
      quality: 85,
    );
    if (photo == null) throw const FormatException('No es una imagen');
    return photo;
  } finally {
    await File(picked.path).delete();
  }
}

/// El paquete reduce hasta que el lado corto mide [side]: se calcula para que el
/// largo quede en [_maxSide]. Con [sample] se abre ya reducida, para no ocupar
/// cientos de MB con una foto grande.
({int side, int sample}) reductionOf((int, int) size) {
  final long = max(size.$1, size.$2);
  final short = min(size.$1, size.$2);
  if (long <= _maxSide) return (side: short, sample: 1);
  var sample = 1;
  while (long ~/ (sample * 2) >= _maxSide) {
    sample *= 2;
  }
  return (side: max(1, short * _maxSide ~/ long), sample: sample);
}

Future<(int, int)> _sizeOf(String path) async {
  final buffer = await ui.ImmutableBuffer.fromFilePath(path);
  final image = await ui.ImageDescriptor.encoded(buffer);
  final size = (image.width, image.height);
  image.dispose();
  buffer.dispose();
  return size;
}
