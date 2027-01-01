import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';

/// RF-27: metas de X veces por semana.
void main() {
  // Un miércoles.
  final hoy = d('2026-12-23');

  TrackedGoal semanal(
    int veces,
    List<String> cumplidos, {
    String createdOn = '2026-11-30',
    LocalDate? restartedOn,
    Set<LocalDate> descansos = const {},
    Set<LocalDate> noPuedo = const {},
  }) => TrackedGoal(
    goalOf(createdOn: createdOn, weeklyTimes: veces, restartedOn: restartedOn),
    {for (final dia in cumplidos) d(dia): CheckInStatus.done},
    restDays: descansos,
    skipped: noPuedo,
  );

  group('la semana', () {
    test('rf27.1 va de lunes a domingo', () {
      expect(hoy.monday, d('2026-12-21'));
      expect(d('2026-12-27').monday, d('2026-12-21'));
      expect(d('2026-12-28').monday, d('2026-12-28'));
    });

    test('rf27.2 dice cuántas van de las pedidas', () {
      final meta = semanal(3, ['2026-12-20', '2026-12-21']);
      expect(meta.weekOn(hoy), const WeekProgress(done: 1, asked: 3));
      expect(goalSemanaFija().weekOn(hoy), isNull);
    });

    test('rf27.4 con menos días disponibles pide solo esos', () {
      // Creada el sábado: quedan dos días.
      final nueva = semanal(3, [], createdOn: '2026-12-19');
      expect(nueva.weekOn(d('2026-12-20'))!.asked, 2);
      // Dos descansos y tres «hoy no puedo».
      final dificil = semanal(
        3,
        [],
        descansos: {d('2026-12-21'), d('2026-12-22')},
        noPuedo: {d('2026-12-23'), d('2026-12-24'), d('2026-12-25')},
      );
      expect(dificil.weekOn(hoy)!.asked, 2);
      // En pausa desde el martes.
      final pausada = TrackedGoal(
        goalOf(weeklyTimes: 3).paused(GoalPause(d('2026-12-22'))),
        const {},
      );
      expect(pausada.weekOn(d('2026-12-21'))!.asked, 1);
    });

    test('rf16.7 lo cumplido en un descanso cuenta', () {
      final meta = semanal(
        3,
        ['2026-12-21'],
        descansos: {for (var i = 0; i < 7; i++) d('2026-12-21').addDays(i)},
      );
      expect(meta.weekOn(hoy), const WeekProgress(done: 1, asked: 1));
    });
  });

  group('la racha', () {
    test('rf27.3 el ejemplo de la especificación son 2 semanas', () {
      final meta = semanal(3, [
        '2026-12-07', '2026-12-09', '2026-12-11', //
        '2026-12-14', '2026-12-15', '2026-12-17', '2026-12-20',
        '2026-12-22',
      ]);
      expect(meta.streak(hoy), 2);
      expect(meta.bestStreak(hoy), 2);
      expect(meta.fulfilledDays, 8);
    });

    test('rf27.3 la semana actual suma al completarla', () {
      final dias = ['2026-12-14', '2026-12-15', '2026-12-21', '2026-12-22'];
      expect(semanal(2, dias).streak(hoy), 2);
      // Una semana sin completar la corta.
      expect(
        semanal(2, ['2026-12-07', '2026-12-08', ...dias.skip(1)]).streak(hoy),
        1,
      );
    });

    test('rf27.4 una semana sin días disponibles no cuenta ni la rompe', () {
      final meta = semanal(
        1,
        ['2026-12-08', '2026-12-22'],
        descansos: {for (var i = 0; i < 7; i++) d('2026-12-14').addDays(i)},
      );
      expect(meta.streak(hoy), 2);
      expect(meta.bestStreak(hoy), 2);
    });

    test('rf26.3 en pausa sigue esperando', () {
      final meta = semanal(1, ['2026-12-08', '2026-12-15']);
      final pausada = TrackedGoal(
        meta.goal.paused(GoalPause(d('2026-12-21'))),
        meta.statuses,
      );
      expect(pausada.streak(hoy), 2);
      expect(pausada.streak(hoy.addDays(60)), 2);
    });

    test('rf16.6 empezar de nuevo la cuenta desde ese día', () {
      final meta = semanal(1, [
        '2026-12-08',
        '2026-12-14',
        '2026-12-22',
      ], restartedOn: d('2026-12-16'));
      // Desde el miércoles 16 no se cumplió: solo queda la actual.
      expect(meta.streak(hoy), 1);
      expect(meta.bestStreak(hoy), 3);
    });
  });

  test('rf27.5 no entra en rescate y un día sin marcar no toca', () {
    final meta = semanal(3, ['2026-12-15']);
    expect(meta.needsRescue(hoy), isFalse);
    expect(meta.isAvailableOn(hoy), isTrue);
    expect(meta.isDueOn(hoy), isFalse);
    expect(meta.isDueOn(d('2026-12-15')), isTrue);
  });

  group('cambiar de ritmo', () {
    late FakeGoalsRepository repositorio;
    late GoalUseCases casos;

    setUp(() {
      repositorio = FakeGoalsRepository();
      casos = GoalUseCases(
        repositorio,
        () => 'nueva',
        () => DateTime(2026, 12, 23, 10),
      );
    });

    Future<Goal> cambiar(Goal meta, {int? veces, Set<int>? dias}) async {
      repositorio.goals
        ..clear()
        ..add(TrackedGoal(meta, const {}));
      final resultado = await casos.edit(
        meta.id,
        GoalDraft.of(meta).copyWith(weeklyTimes: () => veces, days: dias),
      );
      expect(resultado, isA<Ok<void, GoalFailure>>());
      return repositorio.goals.single.goal;
    }

    test('rf27.7 se aplica desde el lunes siguiente', () async {
      final meta = goalOf(days: {1, 3});
      final semanal = await cambiar(meta, veces: 3);
      final lunes = d('2026-12-28');
      expect(semanal.schedules, [
        meta.schedules.single,
        Schedule(lunes, everyDay, 3),
      ]);
      // El formulario muestra lo elegido, aunque aún no empiece.
      expect(GoalDraft.of(semanal).weeklyTimes, 3);
      // De 3 a 4 veces, y de vuelta a días fijos, también el lunes.
      final ya = goalOf(weeklyTimes: 3);
      expect((await cambiar(ya, veces: 4)).schedules.last.weeklyTimes, 4);
      final fija = await cambiar(ya, dias: {2});
      expect(fija.schedules.last, Schedule(lunes, const {2}));
    });

    test('rf27.7 volver atrás antes del lunes quita el cambio', () async {
      final meta = goalOf(days: {1, 3});
      final semanal = await cambiar(meta, veces: 3);
      final otra = await cambiar(semanal, dias: {1, 3});
      expect(otra.rhythmOn(d('2026-12-28')), const Rhythm({1, 3}));
      expect(otra.schedules.where((s) => s.effectiveFrom > hoy), isEmpty);
    });

    test('s126 el día en que se crea, o en pausa, se aplica ya', () async {
      final nueva = goalOf(createdOn: '2026-12-23');
      expect((await cambiar(nueva, veces: 2)).schedules, [
        Schedule(hoy, everyDay, 2),
      ]);
      final pausada = goalOf().paused(GoalPause(d('2026-12-20')));
      final vuelve = await cambiar(pausada, veces: 2);
      expect(vuelve.pauseAt(hoy), isNull);
      expect(vuelve.schedules.last, Schedule(hoy, everyDay, 2));
    });

    test('rf26.1 pausar conserva el ritmo, también el previsto', () async {
      final ya = goalOf(weeklyTimes: 3);
      expect(
        ya.paused(GoalPause(hoy)).resumed(hoy).rhythmOn(hoy).weeklyTimes,
        3,
      );
      final previsto = await cambiar(goalOf(days: {1}), veces: 3);
      final pausada = previsto.paused(GoalPause(hoy, d('2026-12-30')));
      expect(pausada.schedules.last, Schedule(d('2026-12-31'), everyDay, 3));
    });

    test('rf27.3 la racha vuelve a empezar en la otra unidad', () {
      final cambio = d('2026-12-14');
      final fija = goalOf();
      final hechos = {
        for (var i = 0; i < 23; i++)
          d('2026-12-01').addDays(i): CheckInStatus.done,
      };
      final semanal = TrackedGoal(
        fija.reschedule(const Rhythm.weekly(3), cambio, today: cambio),
        hechos,
      );
      expect(semanal.streak(hoy), 2);
      expect(semanal.bestStreak(hoy), 2);
      final deVuelta = TrackedGoal(
        semanal.goal.reschedule(
          const Rhythm(everyDay),
          d('2026-12-21'),
          today: hoy,
        ),
        hechos,
      );
      expect(deVuelta.streak(hoy), 3);
      // El tramo de días más largo fue el primero.
      expect(deVuelta.bestStreak(hoy), 13);
    });

    test('rf27.1 pide de 1 a 6 veces', () async {
      for (final veces in [0, 7]) {
        expect(
          await casos.create(GoalDraft(text: 'Correr', weeklyTimes: veces)),
          isA<Err<Goal, GoalFailure>>().having(
            (r) => r.failure,
            'motivo',
            GoalFailure.weeklyTimesNotAllowed,
          ),
        );
      }
      await casos.create(
        const GoalDraft(text: 'Correr', days: {2}, weeklyTimes: 3),
      );
      // La app 13 necesita los siete días (S-107).
      expect(repositorio.goals.single.goal.schedules, [
        Schedule(hoy, everyDay, 3),
      ]);
    });
  });

  test('rf27 coincide con una regla simple en historiales al azar', () {
    final azar = Random(27);
    for (var caso = 0; caso < 400; caso++) {
      final creada = d('2026-11-02').addDays(azar.nextInt(14));
      final fin = creada.addDays(10 + azar.nextInt(60));
      // Tramos de ritmo que empiezan en lunes, con alguna pausa dentro.
      var meta = goalOf(
        createdOn: '$creada',
        weeklyTimes: azar.nextInt(3) == 0 ? null : 1 + azar.nextInt(6),
      );
      for (
        var lunes = creada.monday.addDays(7);
        lunes <= fin;
        lunes = lunes.addDays(7)
      ) {
        if (azar.nextInt(5) == 0) {
          meta = meta.reschedule(
            azar.nextBool()
                ? Rhythm.weekly(1 + azar.nextInt(6))
                : Rhythm({1 + azar.nextInt(7), 1 + azar.nextInt(7)}),
            lunes,
            today: lunes,
          );
        } else if (azar.nextInt(6) == 0) {
          final desde = lunes.addDays(azar.nextInt(7));
          meta = meta.paused(
            GoalPause(desde, desde.addDays(1 + azar.nextInt(9))),
          );
        }
      }
      final dias = [for (var x = creada; x <= fin; x = x.addDays(1)) x];
      final meta0 = TrackedGoal(
        meta,
        {
          for (final x in dias)
            if (azar.nextInt(10) < 6) x: CheckInStatus.done,
        },
        restDays: {
          for (final x in dias)
            if (azar.nextInt(12) == 0) x,
        },
        skipped: {
          for (final x in dias)
            if (azar.nextInt(12) == 0) x,
        },
      );
      expect(
        (meta0.streak(fin), meta0.bestStreak(fin)),
        _evidente(meta0, fin),
        reason: 'caso $caso',
      );
    }
  });
}

TrackedGoal goalSemanaFija() => TrackedGoal(goalOf(), const {});

/// Lenta y sin trucos: una lista de resultados por día o por semana, con `null`
/// donde cambió el ritmo.
(int, int) _evidente(TrackedGoal meta, LocalDate hoy) {
  final goal = meta.goal;
  final porSemanas = goal.rhythmOn(hoy).weeklyTimes != null;
  final resultados = <bool?>[];
  for (
    var lunes = goal.createdOn.monday;
    lunes <= hoy;
    lunes = lunes.addDays(7)
  ) {
    final semana = [
      for (var i = 0; i < 7; i++)
        if (lunes.addDays(i) >= goal.createdOn) lunes.addDays(i),
    ];
    Schedule vigente(LocalDate x) =>
        goal.schedules.where((s) => s.effectiveFrom <= x).last;
    final semanales = [
      for (final x in semana)
        if (vigente(x).weeklyTimes != null) x,
    ];
    final fijos = [
      for (final x in semana)
        if (vigente(x).weeklyTimes == null && vigente(x).days.isNotEmpty) x,
    ];
    bool libre(LocalDate x) =>
        meta.isFulfilledOn(x) ||
        !(meta.restDays.contains(x) || meta.skipped.contains(x));
    if (porSemanas) {
      if (fijos.isNotEmpty) resultados.add(null);
      if (semanales.isEmpty) continue;
      final disponibles = semanales.where(libre).length;
      final pide = min(vigente(semanales.last).weeklyTimes!, disponibles);
      if (pide == 0) continue;
      final completa = semanales.where(meta.isFulfilledOn).length >= pide;
      if (completa || lunes != hoy.monday) resultados.add(completa);
    } else {
      for (final x in semana) {
        if (x > hoy) continue;
        if (semanales.contains(x)) resultados.add(null);
        if (!fijos.contains(x) || !vigente(x).days.contains(x.weekday)) {
          continue;
        }
        if (!libre(x)) continue;
        final hecho = meta.isFulfilledOn(x);
        if (hecho || x != hoy) resultados.add(hecho);
      }
    }
  }
  final actual = resultados.reversed.takeWhile((r) => r ?? false).length;
  var mejor = 0;
  var serie = 0;
  for (final r in resultados) {
    serie = (r ?? false) ? serie + 1 : 0;
    mejor = max(mejor, serie);
  }
  return (actual, mejor);
}
