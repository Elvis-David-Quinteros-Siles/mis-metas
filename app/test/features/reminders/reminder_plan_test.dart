import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/reminders/domain/reminder_plan.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';

import '../../support/goals.dart';

void main() {
  // Viernes, antes del aviso de la mañana.
  final temprano = DateTime(2026, 12, 25, 6);
  final hoy = d('2026-12-25');
  const horarios = ReminderSettings();

  TrackedGoal meta({
    String id = 'a',
    Set<int> dias = const {1, 2, 3, 4, 5, 6, 7},
    CheckInStatus? marcada,
  }) => TrackedGoal(goalOf(id: id, text: id, days: dias), {hoy: ?marcada});

  List<PlannedReminder> deHoy(List<PlannedReminder> plan) => [
    for (final r in plan)
      if (r.at.isBefore(DateTime(2026, 12, 26))) r,
  ];

  test('rf06.1 por defecto avisa a las 7:40 y a las 20:40', () {
    expect(deHoy(planReminders([meta()], horarios, temprano)), [
      PlannedReminder(
        ReminderKind.morning,
        DateTime(2026, 12, 25, 7, 40),
        const ['a'],
      ),
      PlannedReminder(
        ReminderKind.evening,
        DateTime(2026, 12, 25, 20, 40),
        const ['a'],
      ),
    ]);
  });

  test('rf06.1 cada aviso se puede cambiar o apagar', () {
    final plan = planReminders(
      [meta()],
      horarios.copyWith(
        morningEnabled: false,
        eveningTime: const ReminderTime(21, 5),
      ),
      temprano,
    );
    expect(plan.map((r) => r.kind).toSet(), {ReminderKind.evening});
    expect(plan.first.at, DateTime(2026, 12, 25, 21, 5));
  });

  test('una hora que ya pasó no se programa para hoy', () {
    final plan = planReminders(
      [meta()],
      horarios,
      DateTime(2026, 12, 25, 7, 40),
    );
    expect(deHoy(plan).single.kind, ReminderKind.evening);
  });

  test('s18 no hay aviso en los días sin metas', () {
    final plan = planReminders(
      [
        meta(dias: {1}),
      ],
      horarios,
      temprano,
    );
    final conCantidad = plan.where((r) => r.goals != null);
    expect(conCantidad.map((r) => r.at.weekday).toSet(), {DateTime.monday});
    expect(conCantidad, hasLength(4));
  });

  test('rf06.3 con todo cumplido no hay aviso esa noche, sí las demás', () {
    final tarde = DateTime(2026, 12, 25, 15);
    final plan = planReminders(
      [meta(marcada: CheckInStatus.minimal)],
      horarios,
      tarde,
    );
    expect(deHoy(plan), isEmpty);
    expect(plan.any((r) => r.at == DateTime(2026, 12, 26, 20, 40)), isTrue);
  });

  test('rf06.3 al desmarcar vuelve el aviso de la noche', () {
    final tarde = DateTime(2026, 12, 25, 15);
    final plan = planReminders(
      [meta(marcada: CheckInStatus.none)],
      horarios,
      tarde,
    );
    expect(deHoy(plan), hasLength(1));
  });

  test('rf06.8 cuenta solo lo que falta', () {
    final plan = planReminders(
      [meta(marcada: CheckInStatus.done), meta(id: 'b'), meta(id: 'c')],
      horarios,
      temprano,
    );
    expect(plan.first.goals, ['b', 'c']);
  });

  test('rf06.9 14 días con cantidad y desde el 15 uno general', () {
    final plan = planReminders([meta()], horarios, temprano);
    final conCantidad = plan.where((r) => r.goals != null).toList();
    expect(conCantidad, hasLength(28));
    expect(conCantidad.last.at, DateTime(2027, 1, 7, 20, 40));
    expect(plan.where((r) => r.goals == null), [
      PlannedReminder(ReminderKind.morning, DateTime(2027, 1, 8, 7, 40), null),
      PlannedReminder(ReminderKind.evening, DateTime(2027, 1, 8, 20, 40), null),
    ]);
  });

  group('rf26.3 en pausa no llega ningún aviso', () {
    TrackedGoal enPausa(String id, [LocalDate? hasta]) => TrackedGoal(
      goalOf(id: id, text: id).paused(GoalPause(hoy, hasta)),
      const {},
    );
    List<DateTime> generales(List<TrackedGoal> metas) => [
      for (final r in planReminders(metas, horarios, temprano))
        if (r.isGeneral) r.at,
    ];

    test('todas sin fecha final: tampoco el general', () {
      expect(
        planReminders([enPausa('a'), enPausa('b')], horarios, temprano),
        isEmpty,
      );
    });

    test('con una fecha lejana, el general empieza al volver', () {
      final metas = [
        enPausa('a'),
        enPausa('b', d('2027-02-10')),
        enPausa('c', d('2027-01-31')),
      ];
      expect(planReminders(metas, horarios, temprano), hasLength(2));
      expect(generales(metas), [
        DateTime(2027, 2, 1, 7, 40),
        DateTime(2027, 2, 1, 20, 40),
      ]);
    });

    test('si vuelve antes de 14 días, avisa desde ese día', () {
      final metas = [enPausa('a', d('2026-12-27'))];
      final plan = planReminders(metas, horarios, temprano);
      expect(plan.first.at, DateTime(2026, 12, 28, 7, 40));
      expect(generales(metas).first, DateTime(2027, 1, 8, 7, 40));
    });

    test('las que siguen activas avisan como siempre', () {
      final metas = [enPausa('a'), meta(id: 'b')];
      expect(planReminders(metas, horarios, temprano).first.goals, ['b']);
      expect(generales(metas).first, DateTime(2027, 1, 8, 7, 40));
    });
  });

  test('sin ninguna meta no hay avisos', () {
    expect(planReminders(const [], horarios, temprano), isEmpty);
  });

  test('cada aviso conserva su id al volver a planear', () {
    int? id(DateTime ahora) => planReminders(
      [meta()],
      horarios,
      ahora,
    ).where((r) => r.at == DateTime(2026, 12, 28, 7, 40)).firstOrNull?.id;
    expect(id(temprano), id(DateTime(2026, 12, 27, 9)));
    final ids = planReminders([meta()], horarios, temprano).map((r) => r.id);
    expect(ids.toSet(), hasLength(30));
  });

  test('las horas se leen y se escriben como en el servidor', () {
    expect('${const ReminderTime(7, 5)}', '07:05');
    expect(ReminderTime.parse('20:40:00'), const ReminderTime(20, 40));
  });

  group('rf31.5 las fechas especiales', () {
    SpecialDate fecha(String dia, int? antes, {bool cadaAnio = true}) =>
        SpecialDate(
          id: '$dia $antes',
          name: dia,
          date: d(dia),
          yearly: cadaAnio,
          remindBefore: antes,
        );
    List<PlannedReminder> conFechas(
      List<SpecialDate> fechas, {
      List<TrackedGoal> metas = const [],
      ReminderSettings ajustes = horarios,
      DateTime? ahora,
    }) => [
      for (final r in planReminders(
        metas,
        ajustes,
        ahora ?? temprano,
        dates: fechas,
      ))
        if (r.dates.isNotEmpty) r,
    ];

    test('van con el aviso de la mañana, con los días que faltan', () {
      final plan = conFechas(
        [
          fecha('1960-12-25', 0),
          fecha('1960-12-26', 1),
          fecha('1961-01-01', 7),
        ],
        metas: [meta()],
      );
      expect(plan.first.kind, ReminderKind.morning);
      expect(plan.first.at, DateTime(2026, 12, 25, 7, 40));
      expect(plan.first.goals, ['a']);
      expect(plan.first.dates, [
        (name: '1960-12-25', daysLeft: 0),
        (name: '1960-12-26', daysLeft: 1),
        (name: '1961-01-01', daysLeft: 7),
      ]);
    });

    test('s117 llegan también sin metas, o con todas en pausa', () {
      final enPausa = TrackedGoal(goalOf().paused(GoalPause(hoy)), const {});
      for (final metas in [
        <TrackedGoal>[],
        [enPausa],
      ]) {
        final plan = planReminders(
          metas,
          horarios,
          temprano,
          dates: [fecha('1960-12-28', 1)],
        );
        expect(plan, hasLength(1));
        expect(plan.single.at, DateTime(2026, 12, 27, 7, 40));
        expect(plan.single.goals, isEmpty);
        expect(plan.single.isGeneral, isFalse);
      }
    });

    test('s117 con el aviso de la mañana apagado no llegan', () {
      final soloNoche = horarios.copyWith(morningEnabled: false);
      expect(conFechas([fecha('1960-12-28', 1)], ajustes: soloNoche), isEmpty);
    });

    test('sin recuerdo, o si ya pasó, tampoco', () {
      expect(conFechas([fecha('1960-12-28', null)]), isEmpty);
      expect(conFechas([fecha('2026-12-24', 0, cadaAnio: false)]), isEmpty);
      expect(
        conFechas([
          fecha('2026-12-25', 0, cadaAnio: false),
        ], ahora: DateTime(2026, 12, 25, 9)),
        isEmpty,
      );
    });

    test('s135 se programan con un año de antelación', () {
      final plan = conFechas([fecha('1960-06-10', 7)], metas: [meta()]);
      expect(plan.single.at, DateTime(2027, 6, 3, 7, 40));
      expect(plan.single.goals, isEmpty);
      final todo = planReminders(
        [meta()],
        horarios,
        temprano,
        dates: [fecha('1960-06-10', 7)],
      );
      expect(todo, hasLength(31));
      expect({for (final r in todo) r.id}, hasLength(31));
    });
  });

  test('rf16.4 no hay avisos en un descanso, tampoco si es mañana', () {
    final maniana = hoy.addDays(1);
    for (final libre in [hoy, maniana]) {
      final plan = planReminders(
        [
          TrackedGoal(goalOf(text: 'a'), const {}, restDays: {libre}),
        ],
        horarios,
        temprano,
      );
      final fechas = {for (final r in plan) LocalDate.of(r.at)};
      expect(fechas, isNot(contains(libre)));
      expect(fechas, contains(libre == hoy ? maniana : hoy));
    }
  });

  test('rf16.4 «hoy no puedo» no cuenta como pendiente', () {
    final plan = planReminders(
      [
        meta(),
        TrackedGoal(
          goalOf(id: 'b', text: 'b'),
          const {},
          skipped: {hoy},
        ),
      ],
      horarios,
      temprano,
    );
    expect(deHoy(plan).map((r) => r.goals), everyElement(['a']));
  });
}
