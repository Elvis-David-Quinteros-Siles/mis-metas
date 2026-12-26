import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mismetas/features/goals/domain/photos.dart';

/// Lado más largo de una foto guardada (RF-07.2).
const _maxSide = 1600;

/// Abre la galería o la cámara. Da un JPEG reducido, derecho y sin metadatos, o
/// nulo si no se eligió nada.
Future<Uint8List?> pickPhonePhoto(PhotoSource source) async {
  final picked = await ImagePicker().pickImage(
    source: switch (source) {
      PhotoSource.gallery => ImageSource.gallery,
      PhotoSource.camera => ImageSource.camera,
    },
    maxWidth: _maxSide.toDouble(),
    maxHeight: _maxSide.toDouble(),
    requestFullMetadata: false,
  );
  if (picked == null) return null;
  try {
    // El selector copia los metadatos, también la ubicación: aquí se quitan.
    final photo = await FlutterImageCompress.compressWithFile(
      picked.path,
      minWidth: _maxSide,
      minHeight: _maxSide,
      quality: 85,
    );
    if (photo == null) throw const FormatException('No es una imagen');
    return photo;
  } finally {
    await File(picked.path).delete();
  }
}
