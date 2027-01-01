import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/domain/win.dart';
import 'package:mismetas/features/planner/domain/planner.dart';

import '../../support/goals.dart';

void main() {
  final hoy = d('2026-12-25');

  Letter carta({
    String id = 'carta-1',
    String abrir = '2027-01-10',
    String? abierta,
  }) => Letter(
    id: id,
    text: 'Hola, yo del futuro',
    writtenOn: hoy,
    openOn: d(abrir),
    openedOn: abierta == null ? null : d(abierta),
  );

  group('cartas', () {
    test('rf34.1 se abre desde 7 días hasta 5 años después', () {
      expect(Letter.canOpenOn(d('2026-12-31'), today: hoy), isFalse);
      expect(Letter.canOpenOn(d('2027-01-01'), today: hoy), isTrue);
      expect(Letter.canOpenOn(d('2031-12-25'), today: hoy), isTrue);
      expect(Letter.canOpenOn(d('2031-12-26'), today: hoy), isFalse);
    });

    test('rf34.1 cinco años después de un 29 de febrero es el 28', () {
      // La misma cuenta que hace el servidor.
      expect(Letter.lastOpening(d('2028-02-29')), d('2033-02-28'));
    });

    test('s155 a los meses, el mismo día o el último del mes', () {
      expect(Letter.monthsAfter(d('2027-01-08'), 6), d('2027-07-08'));
      expect(Letter.monthsAfter(d('2026-08-31'), 6), d('2027-02-28'));
      expect(Letter.monthsAfter(d('2026-12-25'), 1), d('2027-01-25'));
      expect(Letter.monthsAfter(d('2028-02-29'), 12), d('2029-02-28'));
      // Un mes siempre alcanza los 7 días.
      expect(
        Letter.canOpenOn(
          Letter.monthsAfter(d('2027-01-31'), 1),
          today: d('2027-01-31'),
        ),
        isTrue,
      );
    });

    test('rf34.2 cerrada no da su texto, ni siquiera el día en que toca', () {
      final cerrada = carta();
      expect(cerrada.readableText, isNull);
      expect(cerrada.canBeOpened(d('2027-01-09')), isFalse);
      expect(cerrada.canBeOpened(d('2027-01-10')), isTrue);
      expect(carta(abierta: '2027-01-10').readableText, 'Hola, yo del futuro');
    });

    test('rf34.2 su texto no aparece al escribirla en un registro', () {
      expect('${carta()}', isNot(contains('futuro')));
      expect(
        '${Win(id: 'l', text: 'Aprobé', date: hoy)}',
        isNot(contains('Aprobé')),
      );
    });

    test('rf34.3 Hoy ofrece primero la que espera desde hace más tiempo', () {
      final cartas = [
        carta(id: 'futura', abrir: '2027-03-01'),
        carta(id: 'reciente', abrir: '2027-01-12'),
        carta(id: 'antigua'),
        carta(id: 'leida', abrir: '2027-01-02', abierta: '2027-01-02'),
      ];
      expect(letterToOffer(cartas, d('2027-01-12'))?.id, 'antigua');
      expect(letterToOffer(cartas, d('2027-01-09')), isNull);
    });

    test('rf34.3 una carta abierta no se vuelve a ofrecer', () {
      final leida = carta(abierta: '2027-01-10');
      expect(leida.canBeOpened(d('2027-01-11')), isFalse);
      expect(letterToOffer([leida], d('2027-01-11')), isNull);
    });
  });

  group('lo logré', () {
    test('rf34.4 reúne lo escrito y las metas grandes terminadas', () {
      final logros = achievedOf(
        [
          Win(id: 'a', text: 'Aprobé el examen', date: d('2026-05-10')),
          Win(id: 'b', text: 'Corrí 5 km', date: d('2026-12-01')),
        ],
        [
          const Project(id: 'p', name: 'En marcha'),
          Project(id: 'q', name: 'Tesis', finishedOn: d('2026-08-20')),
        ],
      );
      expect(logros.map((l) => l.text), [
        'Corrí 5 km',
        'Tesis',
        'Aprobé el examen',
      ]);
      // Una meta grande se elimina desde «Planes», no desde aquí.
      expect(logros.map((l) => l.win?.id), ['b', null, 'a']);
      expect(logros.map((l) => l.project?.id), [null, 'q', null]);
    });
  });
}
