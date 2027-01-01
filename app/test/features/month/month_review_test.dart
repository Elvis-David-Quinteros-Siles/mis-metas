import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/domain/month_review.dart';

import '../../support/goals.dart';

void main() {
  /// Creada el [desde], cumplida en [dias].
  TrackedGoal meta(
    String id,
    Iterable<LocalDate> dias, {
    String desde = '2026-10-01',
    bool dejar = false,
  }) => TrackedGoal(goalOf(id: id, createdOn: desde, quitting: dejar), {
    for (final dia in dias) dia: CheckInStatus.done,
  });

  Iterable<LocalDate> del(String mes, int desde, int hasta) => [
    for (var dia = desde; dia <= hasta; dia++)
      d('$mes-${'$dia'.padLeft(2, '0')}'),
  ];

  group('mejor hora', () {
    TrackedGoal conHoras(Map<String, int> horas) => TrackedGoal(
      goalOf(createdOn: '2026-10-01'),
      {for (final dia in horas.keys) d(dia): CheckInStatus.done},
      hours: {
        for (final MapEntry(:key, :value) in horas.entries) d(key): value,
      },
    );

    Map<String, int> dias(List<int> horas) => {
      for (final (i, hora) in horas.indexed)
        '2026-11-${'${i + 1}'.padLeft(2, '0')}': hora,
    };

    test('rf33.1 con menos de 10 días con hora no dice nada', () {
      expect(conHoras(dias(List.filled(9, 7))).bestHour, isNull);
      expect(conHoras(dias(List.filled(10, 7))).bestHour, 7);
    });

    test('rf33.1 junta dos horas seguidas', () {
      // A las 20 hay 4, pero entre las 7 y las 9 hay 6.
      expect(conHoras(dias([20, 20, 20, 20, 7, 7, 7, 8, 8, 8])).bestHour, 7);
    });

    test('rf33.1 en un empate gana la más temprana', () {
      expect(conHoras(dias([20, 20, 20, 20, 20, 7, 7, 7, 7, 7])).bestHour, 7);
    });

    test('rf33.1 la última franja termina a medianoche', () {
      expect(conHoras(dias(List.filled(10, 23))).bestHour, 22);
      expect(conHoras(dias(List.filled(10, 0))).bestHour, 0);
    });

    test('rf33.2 un día que se desmarcó no cuenta', () {
      final meta = TrackedGoal(
        goalOf(createdOn: '2026-10-01'),
        {for (final dia in del('2026-11', 1, 9)) dia: CheckInStatus.done},
        hours: {for (final dia in del('2026-11', 1, 10)) dia: 7},
      );
      expect(meta.bestHour, isNull);
    });
  });

  group('comparación', () {
    test('rf33.3 un mes terminado se compara entero', () {
      final metas = [
        meta('a', [...del('2026-10', 1, 31), ...del('2026-11', 1, 20)]),
      ];
      final c = MonthComparison.of(
        metas,
        const Month(2026, 11),
        today: d('2026-12-25'),
      )!;
      expect((c.fulfilled, c.fulfilledBefore), (20, 31));
      expect((c.sunny, c.sunnyBefore), (20, 31));
      expect(c.untilDay, isNull);
    });

    test('rf33.3 el mes en curso se compara hasta el mismo día', () {
      final metas = [
        meta('a', [...del('2026-11', 1, 30), ...del('2026-12', 1, 5)]),
      ];
      final c = MonthComparison.of(
        metas,
        const Month(2026, 12),
        today: d('2026-12-06'),
      )!;
      expect((c.fulfilled, c.fulfilledBefore), (5, 6));
      expect(c.untilDay, 6);
    });

    test('rf33.3 el 31 se compara con un mes más corto', () {
      final metas = [
        meta('a', [...del('2026-11', 1, 30), ...del('2026-12', 1, 31)]),
      ];
      final c = MonthComparison.of(
        metas,
        const Month(2026, 12),
        today: d('2026-12-31'),
      )!;
      expect((c.fulfilled, c.fulfilledBefore), (31, 30));
    });

    test('rf33.3 el primer mes no tiene con qué compararse', () {
      final metas = [meta('a', del('2026-12', 1, 5), desde: '2026-12-01')];
      expect(
        MonthComparison.of(
          metas,
          const Month(2026, 12),
          today: d('2026-12-06'),
        ),
        isNull,
      );
      expect(
        MonthComparison.of(
          const [],
          const Month(2026, 12),
          today: d('2026-12-06'),
        ),
        isNull,
      );
    });

    test(
      'rf33.3 si empezó a mitad del mes anterior y aún no llega, no dice 0',
      () {
        final metas = [meta('a', del('2026-12', 1, 5), desde: '2026-11-20')];
        expect(
          MonthComparison.of(
            metas,
            const Month(2026, 12),
            today: d('2026-12-06'),
          ),
          isNull,
        );
      },
    );
  });

  group('revisión', () {
    const noviembre = Month(2026, 11);
    final hoy = d('2026-12-02');

    MonthReviewSummary revisar(
      List<TrackedGoal> metas, [
      List<DayNote> notas = const [],
    ]) => MonthReviewSummary.of(metas, notas, noviembre, today: hoy);

    test('rf33.5 la más constante es la de mayor porcentaje', () {
      final resumen = revisar([
        meta('a', del('2026-11', 1, 15)),
        meta('b', del('2026-11', 11, 30), desde: '2026-11-11'),
        // Empezó el último día: 100 %, pero dice muy poco.
        meta('c', del('2026-11', 30, 30), desde: '2026-11-30'),
      ]);
      expect(resumen.steadiest?.id, 'b');
      expect(resumen.month.fulfilled, 36);
    });

    test('rf28.2 un hábito para dejar no tiene porcentaje', () {
      final resumen = revisar([
        meta('dejar', del('2026-11', 1, 30), dejar: true),
        meta('a', del('2026-11', 1, 10)),
      ]);
      expect(resumen.steadiest?.id, 'a');
    });

    test('rf33.5 sin nada cumplido no hay más constante', () {
      expect(revisar([meta('a', const [])]).steadiest, isNull);
    });

    test('rf33.5 reúne los ánimos y las notas del mes, en orden', () {
      final resumen = revisar(
        [meta('a', const [])],
        [
          DayNote(d('2026-11-20'), text: 'Segunda', mood: Mood.calm),
          DayNote(d('2026-11-03'), text: 'Primera'),
          DayNote(d('2026-11-04'), mood: Mood.calm),
          DayNote(d('2026-11-05'), mood: Mood.radiant),
          DayNote(d('2026-10-31'), text: 'Otro mes', mood: Mood.tough),
          DayNote(d('2026-11-06')),
        ],
      );
      expect(resumen.moods, {Mood.radiant: 1, Mood.calm: 2});
      expect(resumen.moods.keys, [Mood.radiant, Mood.calm]);
      expect([for (final n in resumen.notes) n.text], ['Primera', 'Segunda']);
    });
  });

  group('ofrecer la revisión', () {
    final metas = [meta('a', del('2026-11', 1, 3))];

    Month? ofrecer(String hoy, {Month? antes, List<TrackedGoal>? de}) =>
        reviewToOffer(de ?? metas, const [], today: d(hoy), offered: antes);

    test('rf33.6 los primeros 7 días del mes siguiente', () {
      expect(ofrecer('2026-12-01'), const Month(2026, 11));
      expect(ofrecer('2026-12-07'), const Month(2026, 11));
      expect(ofrecer('2026-12-08'), isNull);
    });

    test('rf33.6 una sola vez', () {
      expect(ofrecer('2026-12-02', antes: const Month(2026, 11)), isNull);
      expect(
        ofrecer('2026-12-02', antes: const Month(2026, 10)),
        const Month(2026, 11),
      );
    });

    test('rf33.6 si no hubo nada ese mes, no se ofrece', () {
      expect(ofrecer('2026-12-02', de: [meta('a', const [])]), isNull);
      expect(
        reviewToOffer(
          [meta('a', const [])],
          [DayNote(d('2026-11-03'), mood: Mood.calm)],
          today: d('2026-12-02'),
          offered: null,
        ),
        const Month(2026, 11),
      );
    });
  });
}
