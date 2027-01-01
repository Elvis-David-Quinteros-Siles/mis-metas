import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/planner/domain/day_agenda.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';
import 'package:mismetas/features/today/domain/day_view.dart';

import '../../support/goals.dart';

void main() {
  final hoy = d('2026-12-25');

  TrackedGoal meta(
    String id, {
    bool importante = false,
    bool enRescate = false,
    DayPart momento = DayPart.morning,
  }) => TrackedGoal(
    goalOf(id: id, text: id, important: importante, dayPart: momento),
    {
      if (!enRescate)
        for (var atras = 1; atras < 3; atras++)
          hoy.addDays(-atras): CheckInStatus.done,
    },
  );

  Task tarea(String id, {bool hecha = false}) =>
      Task(id: id, text: id, plannedOn: hoy, doneOn: hecha ? hoy : null);

  DayView ver(
    List<TrackedGoal> metas,
    List<Task> tareas,
    List<String> elegidas,
  ) => DayView.of(
    DayPlan.of(metas, hoy, today: hoy),
    DayAgenda.of(Planner.of(tareas), hoy, today: hoy),
    focus: elegidas,
  );

  List<String> ids(Iterable<FirstThing> cosas) => [for (final c in cosas) c.id];
  List<String> metasDe(DayView vista) => [
    for (final s in vista.sections)
      for (final g in s.goals) g.goal.id,
  ];

  test('rf31.7 van rescate, elegidas y después las importantes', () {
    final vista = ver(
      [
        meta('a'),
        meta('importante', importante: true),
        meta('b', momento: DayPart.night),
        meta('rescate', enRescate: true),
      ],
      [tarea('t1'), tarea('t2')],
      ['t2', 'b'],
    );
    expect([for (final g in vista.rescue) g.goal.id], ['rescate']);
    expect(ids(vista.first), ['t2', 'b']);
    expect(metasDe(vista), ['importante', 'a']);
    expect([for (final e in vista.entries) e.id], ['t1']);
    // El momento que se quedó sin metas no aparece.
    expect(vista.sections, hasLength(1));
  });

  test('rf31.7 una elegida en rescate se queda en rescate', () {
    final vista = ver([meta('a', enRescate: true), meta('b')], [], ['a', 'b']);
    expect([for (final g in vista.rescue) g.goal.id], ['a']);
    expect(ids(vista.first), ['b']);
  });

  test('s139 una hecha no cambia de sitio, y una que ya no está se ignora', () {
    final vista = ver([meta('a')], [tarea('t', hecha: true)], ['no', 't']);
    expect(ids(vista.first), ['t']);
    expect(vista.entries, isEmpty);
  });

  test('sin nada elegido queda como estaba', () {
    final plan = DayPlan.of([meta('a')], hoy, today: hoy);
    final vista = DayView.of(plan, const DayAgenda());
    expect(vista.first, isEmpty);
    expect(vista.sections, plan.sections);
  });
}
