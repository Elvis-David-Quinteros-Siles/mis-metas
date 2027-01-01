import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/win.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/domain/year_summary.dart';
import 'package:mismetas/features/planner/domain/planner.dart';

import '../../support/goals.dart';

void main() {
  /// Cumplida [cuantos] días seguidos desde [primero].
  TrackedGoal meta(
    String id,
    String primero,
    int cuantos, {
    String? creada,
    int? veces,
  }) => TrackedGoal(
    goalOf(id: id, createdOn: creada ?? primero, weeklyTimes: veces),
    {
      for (var i = 0; i < cuantos; i++)
        d(primero).addDays(i): CheckInStatus.done,
    },
  );

  YearSummary resumen(
    List<TrackedGoal> metas, {
    int year = 2026,
    String hoy = '2027-01-05',
    List<Win> wins = const [],
    List<Project> projects = const [],
  }) => YearSummary.of(metas, wins, projects, year, today: d(hoy));

  group('resumen del año', () {
    test('rf34.5 suma los días cumplidos y los de sol de cada mes', () {
      final metas = [meta('a', '2026-11-20', 20), meta('b', '2026-11-20', 5)];
      final anual = resumen(metas);
      expect(anual.fulfilled, 25);
      expect(anual.sunny, 5);
      final meses = [
        for (var m = 1; m <= 12; m++)
          MonthSummary.of(metas, Month(2026, m), today: d('2027-01-05')),
      ];
      expect(anual.sunny, meses.fold(0, (s, m) => s + m.sunnyDays.length));
    });

    test('rf34.5 en el cambio de año, cada día cuenta en el suyo', () {
      final metas = [meta('a', '2026-12-28', 8)];
      expect(resumen(metas).fulfilled, 4);
      expect(resumen(metas, year: 2027).fulfilled, 4);
      expect(resumen(metas).streak?.length, 4);
      expect(resumen(metas, year: 2027).streak?.length, 4);
    });

    test('rf34.5 la mejor racha es la más larga de todas las metas', () {
      final anual = resumen([
        meta('corta', '2026-03-01', 4),
        meta('larga', '2026-03-01', 12),
      ]);
      expect(anual.streak?.goal.id, 'larga');
      expect(anual.streak?.length, 12);
      expect(anual.streak?.inWeeks, isFalse);
    });

    test('rf34.5 una racha en semanas se compara por los días que abarca', () {
      // 3 semanas completas desde el lunes 2 de marzo, frente a 12 días.
      final semanal = meta('semanal', '2026-03-02', 21, veces: 3);
      final anual = resumen([meta('diaria', '2026-03-01', 12), semanal]);
      expect(anual.streak?.goal.id, 'semanal');
      expect(anual.streak?.length, 3);
      expect(anual.streak?.inWeeks, isTrue);
    });

    test('rf34.5 un logro cuenta en el año en que se alcanzó', () {
      // El de 7 días, el 31 de diciembre; el de 30, ya en enero.
      final metas = [meta('a', '2026-12-25', 30)];
      expect(resumen(metas, hoy: '2027-01-30').achievements, 1);
      expect(resumen(metas, year: 2027, hoy: '2027-01-30').achievements, 1);
    });

    test('rf34.5 lo logrado y las metas grandes son las de ese año', () {
      final anual = resumen(
        [],
        wins: [
          Win(id: 'a', text: 'Este', date: d('2026-12-31')),
          Win(id: 'b', text: 'Otro', date: d('2027-01-01')),
        ],
        projects: [
          Project(id: 'p', name: 'Tesis', finishedOn: d('2026-01-01')),
          Project(id: 'q', name: 'Casa', finishedOn: d('2025-12-31')),
          const Project(id: 'r', name: 'En marcha'),
        ],
      );
      expect(anual.achieved.map((l) => l.text), ['Este', 'Tesis']);
      expect(anual.finishedProjects, 1);
    });

    test('rf34.5 con un solo día cumplido no inventa una racha', () {
      final anual = resumen([meta('a', '2026-12-31', 1)]);
      expect(anual.fulfilled, 1);
      expect(anual.streak, isNull);
      expect(anual.isEmpty, isFalse);
    });

    test('rf34.5 un año sin nada está vacío', () {
      expect(resumen([]).isEmpty, isTrue);
      expect(resumen([meta('a', '2026-12-01', 0)]).isEmpty, isTrue);
    });
  });

  group('el año que se abre desde «Tu mes»', () {
    int anual(String mes, {String hoy = '2027-01-20', String de = '2026-12'}) =>
        yearOfMonth(
          Month.of(d('$mes-01')),
          first: Month.of(d('$de-01')),
          today: d(hoy),
        );

    test('s156 el del mes que se mira', () {
      expect(anual('2026-12'), 2026);
      expect(anual('2027-03', hoy: '2027-03-05'), 2027);
      expect(anual('2027-01', hoy: '2027-03-05'), 2027);
    });

    test('s156 en enero, el que acaba de terminar, si había metas', () {
      expect(anual('2027-01'), 2026);
      expect(anual('2027-01', de: '2027-01'), 2027);
    });

    test('s156 desde el 26 de diciembre ya se dice cómo fue', () {
      expect(isYearOver(2027, d('2027-12-25')), isFalse);
      expect(isYearOver(2027, d('2027-12-26')), isTrue);
      expect(isYearOver(2026, d('2027-01-01')), isTrue);
    });
  });

  group('cuándo se ofrece', () {
    final metas = [meta('a', '2026-12-01', 40)];
    int? oferta(String hoy, {int? ofrecido, List<TrackedGoal>? de}) =>
        yearToOffer(
          de ?? metas,
          const [],
          const [],
          today: d(hoy),
          offered: ofrecido,
        )?.year;

    test('rf34.6 del 26 de diciembre al 15 de enero', () {
      expect(oferta('2026-12-25'), isNull);
      expect(oferta('2026-12-26'), 2026);
      expect(oferta('2026-12-31'), 2026);
      expect(oferta('2027-01-01'), 2026);
      expect(oferta('2027-01-15'), 2026);
      expect(oferta('2027-01-16'), isNull);
    });

    test('rf34.6 una vez por año', () {
      expect(oferta('2027-01-02', ofrecido: 2026), isNull);
      expect(oferta('2027-12-28', ofrecido: 2026), 2027);
    });

    test('rf34.6 un año sin nada no se ofrece', () {
      expect(oferta('2026-12-28', de: []), isNull);
      // Empezó en enero: de 2026 no hay nada que contar.
      expect(oferta('2027-01-05', de: [meta('a', '2027-01-01', 5)]), isNull);
    });
  });
}
