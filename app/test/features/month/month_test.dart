import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/month/domain/month.dart';

import '../../support/goals.dart';

const _done = CheckInStatus.done;
const _minimal = CheckInStatus.minimal;

void main() {
  final hoy = d('2026-12-25');
  const diciembre = Month(2026, 12);

  MonthSummary resumen(List<TrackedGoal> goals, {Month mes = diciembre}) =>
      MonthSummary.of(goals, mes, today: hoy);

  group('rf14 meses', () {
    test('de 28 a 31 días', () {
      expect(const Month(2026, 2).days, 28);
      expect(const Month(2028, 2).days, 29);
      expect(const Month(2026, 11).days, 30);
      expect(diciembre.days, 31);
      expect(resumen([], mes: const Month(2026, 2)).month.days, 28);
    });

    test('pasan de un año a otro', () {
      expect(diciembre.next, const Month(2027, 1));
      expect(const Month(2027, 1).previous, diciembre);
      expect(Month.of(hoy), diciembre);
      expect(diciembre.dayAt(3), d('2026-12-03'));
      expect(const Month(2026, 11) < diciembre, isTrue);
      expect(diciembre < const Month(2026, 11), isFalse);
    });
  });

  test('rf14.1 cada día dice qué pasó, sin nada malo', () {
    final meta = TrackedGoal(
      // Lunes, miércoles y viernes desde el miércoles 2.
      goalOf(createdOn: '2026-12-02', days: {1, 3, 5}),
      {d('2026-12-02'): _done, d('2026-12-04'): _minimal},
    );
    final marcas = resumen([meta]).goals.single.marks;
    expect(marcas, hasLength(31));
    expect(marcas[0], DayMark.before);
    expect(marcas[1], DayMark.done);
    expect(marcas[2], DayMark.free);
    expect(marcas[3], DayMark.minimal);
    expect(marcas[6], DayMark.open);
    expect(marcas[24], DayMark.open);
    expect(marcas[25], DayMark.future);
    expect(marcas[30], DayMark.future);
  });

  test('rf14.1 si cambian los días, cada fecha usa los que tenía', () {
    final meta = TrackedGoal(
      goalOf(
        days: {1},
      ).reschedule(const Rhythm({2}), d('2026-12-10'), today: d('2026-12-10')),
      const {},
    );
    final marcas = resumen([meta]).goals.single.marks;
    expect(marcas[6], DayMark.open); // Lunes 7
    expect(marcas[7], DayMark.free); // Martes 8
    expect(marcas[13], DayMark.free); // Lunes 14
    expect(marcas[14], DayMark.open); // Martes 15
  });

  test('rf14.2 cuenta lo cumplido y los días de sol', () {
    final resultado = resumen([
      TrackedGoal(goalOf(id: 'a'), {
        d('2026-12-01'): _done,
        d('2026-12-02'): _minimal,
        d('2026-12-03'): _done,
      }),
      TrackedGoal(goalOf(id: 'b', days: {2, 4}), {d('2026-12-01'): _done}),
    ]);
    expect(resultado.done, 4);
    // El 3, jueves, faltó la segunda. El 2 no le tocaba.
    expect(resultado.sunnyDays, [1, 2]);
    expect(resultado.dueOn(1), 2);
    expect(resultado.doneOn(1), 2);
    expect(resultado.dueOn(3), 2);
    expect(resultado.doneOn(3), 1);
  });

  test('rf14.2 un día sin metas programadas no es de sol', () {
    final resultado = resumen([
      TrackedGoal(goalOf(createdOn: '2026-12-25', days: {1}), const {}),
    ]);
    expect(resultado.sunnyDays, isEmpty);
  });

  test('s52 hoy sin marcar no cuenta ni rompe la racha del mes', () {
    final meta = TrackedGoal(goalOf(createdOn: '2026-12-20'), {
      for (final dia in ['21', '22', '23', '24']) d('2026-12-$dia'): _done,
    });
    final mes = resumen([meta]).goals.single;
    expect((mes.done, mes.total, mes.bestStreak), (4, 5, 4));

    final marcada = TrackedGoal(meta.goal, {...meta.statuses, hoy: _done});
    final conHoy = resumen([marcada]).goals.single;
    expect((conHoy.done, conHoy.total, conHoy.bestStreak), (5, 6, 5));
  });

  test('rf14.2 un día libre no corta la racha y uno sin marcar sí', () {
    final meta = TrackedGoal(goalOf(days: {1, 3, 5}), {
      d('2026-12-02'): _done,
      d('2026-12-04'): _done,
      d('2026-12-09'): _done,
    });
    expect(resumen([meta]).goals.single.bestStreak, 2);
  });

  test('rf14.3 un mes pasado está completo y sin días futuros', () {
    final meta = TrackedGoal(goalOf(createdOn: '2026-10-30'), {
      d('2026-11-30'): _done,
      d('2026-12-01'): _done,
    });
    final noviembre = resumen([meta], mes: const Month(2026, 11));
    expect(noviembre.done, 1);
    expect(noviembre.lastDay, 30);
    expect(noviembre.goals.single.marks, isNot(contains(DayMark.future)));
    expect(resumen([meta]).lastDay, 25);
  });

  test('rf14.3 no aparecen las metas creadas después del mes', () {
    final vieja = TrackedGoal(goalOf(id: 'vieja', createdOn: '2026-11-15'), {});
    final nueva = TrackedGoal(goalOf(id: 'nueva', createdOn: '2026-12-02'), {});
    final noviembre = resumen([vieja, nueva], mes: const Month(2026, 11));
    expect([for (final g in noviembre.goals) g.goal.id], ['vieja']);
    expect(MonthSummary.firstMonth([nueva, vieja]), const Month(2026, 11));
  });

  test('s48 cada meta conserva su color aunque falten otras', () {
    final nueva = TrackedGoal(goalOf(id: 'nueva', createdOn: '2026-12-02'), {});
    final vieja = TrackedGoal(goalOf(id: 'vieja', createdOn: '2026-11-15'), {});
    final noviembre = resumen([nueva, vieja], mes: const Month(2026, 11));
    expect(noviembre.goals.single.order, 1);
  });

  test('rf14.4 la rueda lleva 8 y la lista todas', () {
    final resultado = resumen([
      for (var i = 0; i < 10; i++) TrackedGoal(goalOf(id: '$i'), const {}),
    ]);
    expect(resultado.goals, hasLength(10));
    expect(resultado.onWheel, hasLength(8));
  });
}
