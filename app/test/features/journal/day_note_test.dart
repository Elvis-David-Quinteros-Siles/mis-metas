import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';

import '../../support/goals.dart';

void main() {
  final hoy = d('2026-12-25');

  test('rf32.3 se escribe hoy y los 6 días anteriores', () {
    expect(DayNote.canWrite(hoy, today: hoy), isTrue);
    expect(DayNote.canWrite(hoy.addDays(-6), today: hoy), isTrue);
    expect(DayNote.canWrite(hoy.addDays(-7), today: hoy), isFalse);
    expect(DayNote.canWrite(hoy.addDays(1), today: hoy), isFalse);
  });

  test('rf32.1 la nota y el ánimo son independientes', () {
    expect(DayNote(hoy).isEmpty, isTrue);
    expect(DayNote(hoy, text: 'Bien').isEmpty, isFalse);
    expect(DayNote(hoy, mood: Mood.tired).isEmpty, isFalse);
  });
}
