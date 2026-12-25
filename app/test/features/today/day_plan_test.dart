import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';

import '../../support/goals.dart';

void main() {
  final hoy = d('2026-12-25'); // viernes

  test('rf04.1 agrupa por momento las metas programadas ese día', () {
    final plan = DayPlan.of(
      [
        TrackedGoal(goalOf(id: 'a', createdOn: '2026-12-25'), const {}),
        TrackedGoal(goalOf(id: 'b', dayPart: DayPart.night), {
          hoy: CheckInStatus.done,
        }),
        TrackedGoal(goalOf(id: 'c', dayPart: DayPart.morning), {
          hoy: CheckInStatus.minimal,
        }),
        TrackedGoal(goalOf(id: 'd', days: {1}), const {}),
        TrackedGoal(
          goalOf(id: 'e', dayPart: DayPart.night, createdOn: '2026-12-25'),
          const {},
        ),
      ],
      hoy,
      today: hoy,
    );

    expect(plan.sections.map((s) => s.part), [
      DayPart.morning,
      DayPart.night,
      DayPart.anytime,
    ]);
    expect(plan.sections[1].goals.map((g) => g.goal.id), ['b', 'e']);
    expect((plan.done, plan.total), (2, 4));
    expect(plan.progress, 0.5);
    expect(plan.isComplete, isFalse);
  });

  test('rf04.1 un día sin metas no tiene progreso ni está completo', () {
    final plan = DayPlan.of(
      [
        TrackedGoal(goalOf(days: {1}), const {}),
      ],
      hoy,
      today: hoy,
    );
    expect(plan.sections, isEmpty);
    expect(plan.progress, 0);
    expect(plan.isComplete, isFalse);
  });

  test('rf04.5 la semana son hoy y los 6 días anteriores', () {
    final semana = weekOf([
      TrackedGoal(goalOf(), {hoy: CheckInStatus.done}),
    ], hoy);
    expect(semana, hasLength(7));
    expect(semana.first.date, d('2026-12-19'));
    expect(semana.last.date, hoy);
    expect(semana.last.isComplete, isTrue);
    expect(semana.first.isComplete, isFalse);
  });

  test('rf04.4 las metas en rescate van primero, solo hoy', () {
    final metas = [
      TrackedGoal(goalOf(id: 'al-dia'), {d('2026-12-24'): CheckInStatus.done}),
      TrackedGoal(goalOf(id: 'rescate'), const {}),
    ];
    final plan = DayPlan.of(metas, hoy, today: hoy);
    expect(plan.rescue.single.goal.id, 'rescate');
    expect(plan.sections.single.goals.single.goal.id, 'al-dia');
    expect(plan.total, 2);
    expect(DayPlan.of(metas, d('2026-12-24'), today: hoy).rescue, isEmpty);
  });
}
