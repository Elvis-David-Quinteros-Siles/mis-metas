import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/ids.dart';

void main() {
  test('rf12 los ids son UUIDv7, únicos y ordenados por tiempo', () {
    final formato = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final ids = {for (var i = 0; i < 1000; i++) newUuidV7()};
    expect(ids, hasLength(1000));
    expect(ids, everyElement(matches(formato)));
    final antes = newUuidV7(DateTime.utc(2026));
    final despues = newUuidV7(DateTime.utc(2026, 1, 1, 0, 0, 1));
    expect(antes.compareTo(despues), isNegative);
  });
}
