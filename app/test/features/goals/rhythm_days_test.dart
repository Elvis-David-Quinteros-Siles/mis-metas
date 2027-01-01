import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/companion/domain/week_review.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/reminders/domain/reminder_plan.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';
import 'package:mismetas/features/today/domain/welcome_back.dart';

import '../../support/goals.dart';

/// Cómo llegan los ritmos a Hoy, a los avisos, a «Tu mes» y a la semana.
void main() {
  // Un viernes; la semana empezó el lunes 21.
  final hoy = d('2026-12-25');

  TrackedGoal meta(
    String id, {
    int? veces,
    bool dejar = false,
    List<String> hechos = const [],
    Set<String> noPude = const {},
    String desde = '2026-11-02',
  }) => TrackedGoal(
    goalOf(
      id: id,
      text: id,
      weeklyTimes: veces,
      quitting: dejar,
      createdOn: desde,
    ),
    {for (final dia in hechos) d(dia): CheckInStatus.done},
    skipped: {for (final dia in noPude) d(dia)},
  );

  List<String> ids(Iterable<TrackedGoal> metas) => [
    for (final m in metas) m.goal.id,
  ];

  DayPlan dia(List<TrackedGoal> metas, [String fecha = '2026-12-25']) =>
      DayPlan.of(metas, d(fecha), today: hoy);

  group('Hoy', () {
    test('rf27.2 la semanal está cada día sin contar como pendiente', () {
      final plan = dia([
        meta('correr', veces: 3),
        meta('leer', desde: '2026-12-24'),
      ]);
      expect(ids(plan.goals), ['correr', 'leer']);
      expect((plan.done, plan.total), (0, 1));
      expect(plan.completed, isEmpty);
    });

    test('rf27.2 al llegar pasa a su grupo, y allí se sigue marcando', () {
      final hechos = ['2026-12-21', '2026-12-22', '2026-12-23'];
      final completa = meta('correr', veces: 3, hechos: hechos);
      final plan = dia([completa, meta('leer', desde: '2026-12-24')]);
      expect(ids(plan.completed), ['correr']);
      expect(ids(plan.sections.expand((s) => s.goals)), ['leer']);
      expect(ids(plan.goals), ['leer', 'correr']);
      expect(ids(plan.pending), ['leer']);
      // El lunes siguiente empieza otra vez.
      expect(completa.isWeekCompleteOn(d('2026-12-28')), isFalse);
    });

    test('rf27.5 no impide un día de sol ni entra en rescate', () {
      final plan = dia([
        meta('correr', veces: 3),
        meta('leer', hechos: ['2026-12-25']),
      ]);
      expect(plan.isComplete, isTrue);
      expect(plan.rescue, isEmpty);
    });

    test('rf28.2 un hábito para dejar sin marcar es neutro', () {
      final plan = dia([meta('no fumar', dejar: true)]);
      expect(ids(plan.goals), ['no fumar']);
      expect((plan.done, plan.total), (0, 0));
      expect(plan.rescue, isEmpty);
      final hecha = dia([
        meta('no fumar', dejar: true, hechos: ['2026-12-25']),
      ]);
      expect((hecha.done, hecha.total, hecha.isComplete), (1, 1, true));
    });

    test('rf11 al volver no se sugiere ninguna de las dos', () {
      final metas = [
        meta('correr', veces: 3),
        meta('no fumar', dejar: true),
        meta('leer'),
      ];
      expect(WelcomeBack.suggestion(metas, hoy)!.goal.id, 'leer');
      expect(WelcomeBack.suggestion(metas.take(2).toList(), hoy), isNull);
    });
  });

  group('racha de un hábito para dejar', () {
    test('rf28.3 cuenta los días marcados seguidos', () {
      final m = meta(
        'no fumar',
        dejar: true,
        hechos: [
          '2026-12-18',
          '2026-12-19',
          '2026-12-20',
          '2026-12-23',
          '2026-12-24',
        ],
      );
      expect(m.streak(hoy), 2);
      expect(m.bestStreak(hoy), 3);
      expect(m.fulfilledDays, 5);
      expect(m.needsRescue(hoy), isFalse);
    });

    test('rf16.3 «hoy no puedo» no la corta', () {
      final m = meta(
        'no fumar',
        dejar: true,
        hechos: ['2026-12-22', '2026-12-24'],
        noPude: {'2026-12-23'},
      );
      expect(m.streak(hoy), 2);
    });
  });

  group('avisos', () {
    List<String>? textos(
      List<TrackedGoal> metas,
      ReminderKind tipo, [
      String fecha = '2026-12-25',
    ]) {
      final plan = planReminders(
        metas,
        const ReminderSettings(),
        DateTime(2026, 12, 25, 6),
      );
      return plan
          .where((r) => r.kind == tipo && '${d(fecha)}' == _fecha(r.at))
          .firstOrNull
          ?.goals;
    }

    test('s118 la semanal cuenta de mañana y nunca de noche', () {
      final metas = [meta('correr', veces: 3), meta('leer')];
      expect(textos(metas, ReminderKind.morning), ['correr', 'leer']);
      expect(textos(metas, ReminderKind.evening), ['leer']);
      expect(textos([metas.first], ReminderKind.evening), isNull);
    });

    test('s118 completa no avisa hasta el lunes', () {
      final metas = [
        meta('correr', veces: 2, hechos: ['2026-12-21', '2026-12-22']),
      ];
      expect(textos(metas, ReminderKind.morning), isNull);
      expect(textos(metas, ReminderKind.morning, '2026-12-27'), isNull);
      expect(textos(metas, ReminderKind.morning, '2026-12-28'), ['correr']);
    });

    test('s128 un hábito para dejar avisa también de noche', () {
      final sin = [meta('no fumar', dejar: true)];
      expect(textos(sin, ReminderKind.evening), ['no fumar']);
      final con = [
        meta('no fumar', dejar: true, hechos: ['2026-12-25']),
      ];
      expect(textos(con, ReminderKind.evening), isNull);
    });
  });

  group('Tu mes', () {
    GoalMonth mes(TrackedGoal m, [Month cual = const Month(2026, 12)]) =>
        MonthSummary.of([m], cual, today: hoy).goals.single;

    test('rf27.5 un día sin marcar de una semanal es neutro', () {
      final m = mes(meta('correr', veces: 3, hechos: ['2026-12-02']));
      expect(m.marks[0], DayMark.neutral);
      expect(m.marks[1], DayMark.done);
    });

    test('la semana partida entre dos meses es del mes de su lunes', () {
      // Del lunes 30 de noviembre al domingo 6 de diciembre.
      final m = meta(
        'correr',
        veces: 2,
        hechos: ['2026-12-01', '2026-12-03', '2026-12-08'],
      );
      final diciembre = mes(m);
      // Semanas del 7, del 14 y del 21; la del 21 sigue abierta.
      expect((diciembre.done, diciembre.total), (1, 4));
      expect(diciembre.fulfilled, 3);
      final noviembre = mes(m, const Month(2026, 11));
      // Cinco semanas: la del 30 tiene sus dos veces en diciembre.
      expect((noviembre.done, noviembre.total), (2, 10));
      expect(noviembre.fulfilled, 0);
    });

    test('lo que pasa de las veces pedidas no infla el porcentaje', () {
      final m = mes(
        meta(
          'correr',
          veces: 1,
          desde: '2026-12-07',
          hechos: ['2026-12-07', '2026-12-08', '2026-12-09'],
        ),
      );
      expect((m.done, m.total, m.percent), (1, 2, 50));
    });

    test('rf27.5 la semanal no impide un día de sol', () {
      final resumen = MonthSummary.of(
        [
          meta('correr', veces: 3),
          meta('leer', hechos: ['2026-12-02']),
        ],
        const Month(2026, 12),
        today: hoy,
      );
      expect(resumen.sunnyDays, [2]);
    });

    test('rf28.2 un hábito para dejar no tiene porcentaje', () {
      final m = mes(
        meta(
          'no fumar',
          dejar: true,
          hechos: ['2026-12-02', '2026-12-03', '2026-12-05'],
        ),
      );
      expect(m.percent, isNull);
      expect((m.fulfilled, m.bestStreak), (3, 2));
    });
  });

  test('s121 la semana cuenta lo cumplido y nada como fallado', () {
    final semana = WeekNumbers.of([
      meta('correr', veces: 3, hechos: ['2026-12-21', '2026-12-23']),
      meta('no fumar', dejar: true, hechos: ['2026-12-22']),
    ], hoy);
    expect([for (final g in semana.goals) (g.done, g.due)], [(2, 2), (1, 1)]);
  });
}

String _fecha(DateTime momento) => momento.toIso8601String().substring(0, 10);
