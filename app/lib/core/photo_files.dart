import 'dart:io';
import 'dart:typed_data';

/// Fotos guardadas en la carpeta privada de la app.
class PhotoFiles {
  const PhotoFiles(this._folder);

  final Future<Directory> Function() _folder;

  Future<File> _file(String id) async => File('${(await _folder()).path}/$id');

  Future<Uint8List?> read(String id) async {
    final file = await _file(id);
    return await file.exists() ? file.readAsBytes() : null;
  }

  Future<void> write(String id, List<int> content) async {
    final file = await _file(id);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(content, flush: true);
  }

  Future<void> keepOnly(Set<String> ids) async {
    final folder = await _folder();
    if (!await folder.exists()) return;
    await for (final file in folder.list()) {
      if (!ids.contains(file.uri.pathSegments.last)) await file.delete();
    }
  }

  Future<void> clear() => keepOnly(const {});
}
