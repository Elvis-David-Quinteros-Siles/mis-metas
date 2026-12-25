import 'dart:math';

final _random = Random.secure();

/// Identificador UUIDv7: 48 bits de tiempo y el resto al azar.
String newUuidV7([DateTime? now]) {
  final millis = (now ?? DateTime.now()).millisecondsSinceEpoch;
  final time = millis.toRadixString(16).padLeft(12, '0');
  String hex(int digits) =>
      [for (var i = 0; i < digits; i++) _random.nextInt(16).toRadixString(16)]
          .join();
  final variant = (8 + _random.nextInt(4)).toRadixString(16);
  return '${time.substring(0, 8)}-${time.substring(8)}'
      '-7${hex(3)}-$variant${hex(3)}-${hex(12)}';
}
