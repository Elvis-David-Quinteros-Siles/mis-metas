import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/progress/domain/achievement.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/plant.dart';

import '../../support/goals.dart';

/// Cumplida [cuantos] días, uno sí y otro no, desde el 1 de enero.
TrackedGoal cumplida(int cuantos, {String id = 'leer', bool borrada = false}) {
  final meta = goalOf(id: id, createdOn: '2026-01-01');
  return TrackedGoal(borrada ? meta.deleted(DateTime(2026, 12)) : meta, {
    for (var i = 0; i < cuantos; i++)
      d('2026-01-01').addDays(i * 2): i.isEven
          ? CheckInStatus.done
          : CheckInStatus.minimal,
    d('2026-01-02'): CheckInStatus.none,
  });
}

void main() {
  group('planta', () {
    test('rf18.1 suma todas las metas, también las de «Borradas» (S-65)', () {
      final planta = Plant.of([
        cumplida(6),
        cumplida(3, id: 'agua', borrada: true),
      ], purgedDays: 1);
      expect(planta.days, 10);
      expect(planta.stage, PlantStage.leaves);
      expect(planta.daysToNext, 20);
    });

    test('s90 cada etapa empieza en su día', () {
      for (final etapa in PlantStage.values) {
        expect(Plant(etapa.from).stage, etapa);
        if (etapa.from > 0) {
          expect(Plant(etapa.from - 1).stage.index, etapa.index - 1);
        }
      }
      expect(const Plant(5000).stage, PlantStage.greatTree);
      expect(const Plant(5000).daysToNext, isNull);
    });

    test('rf27.6 una meta semanal suma para la planta, el logro y el reto', () {
      // Cuatro días en una semana que pide tres: el extra también suma.
      final semanal = TrackedGoal(goalOf(weeklyTimes: 3), {
        for (final dia in ['07', '08', '10', '11', '14', '16', '18'])
          d('2026-12-$dia'): CheckInStatus.done,
      });
      expect(Plant.of([semanal]).days, 7);
      expect(Achievement.of(semanal).first.isReached, isTrue);
      final reto = Challenge(
        id: 'r',
        goalId: semanal.goal.id,
        days: 21,
        startedOn: d('2026-12-08'),
      );
      expect(reto.progress(semanal), 6);
    });

    test('rf18.2 un día sin cumplir no la encoge', () {
      final antes = cumplida(10);
      final despues = TrackedGoal(antes.goal, {
        ...antes.statuses,
        for (var i = 0; i < 30; i++)
          d('2026-06-01').addDays(i): CheckInStatus.none,
      });
      expect(Plant.of([despues]), Plant.of([antes]));
    });

    test('rf18.2 eliminar una meta no la encoge', () {
      final antes = Plant.of([cumplida(8), cumplida(4, id: 'agua')]);
      expect(Plant.of([cumplida(8)], purgedDays: 4), antes);
    });
  });

  group('logros', () {
    test('rf18.3 a los 7, 30 y 100 días, aunque no sean seguidos', () {
      final logros = Achievement.of(cumplida(30));
      expect(logros.map((l) => l.milestone), [7, 30, 100]);
      expect(logros.map((l) => l.isReached), [true, true, false]);
      expect(logros.map((l) => l.remaining), [0, 0, 70]);
      // El séptimo día cumplido, uno sí y otro no.
      expect(logros.first.reachedOn, d('2026-01-13'));
      expect(logros.last.reachedOn, isNull);
    });

    test('rf18.3 los días corregidos fuera de orden cuentan por su fecha', () {
      final meta = cumplida(6);
      final corregida = TrackedGoal(meta.goal, {
        ...meta.statuses,
        d('2026-01-02'): CheckInStatus.done,
      });
      expect(Achievement.of(corregida).first.reachedOn, d('2026-01-11'));
    });

    test('s63 corregir un día quita el logro, y no se celebra dos veces', () {
      final celebrados = {(goalId: 'leer', milestone: 7)};
      expect(Achievement.of(cumplida(6)).first.isReached, isFalse);
      expect(Achievement.toCelebrate([cumplida(7)], celebrados), isEmpty);
    });

    test('rf18.4 solo se celebra lo alcanzado y no celebrado', () {
      final pendientes = Achievement.toCelebrate(
        [cumplida(30), cumplida(3, id: 'agua')],
        {(goalId: 'leer', milestone: 7)},
      );
      expect(pendientes.map((l) => l.key), [(goalId: 'leer', milestone: 30)]);
    });

    test('s64 una meta en «Borradas» no se celebra', () {
      expect(
        Achievement.toCelebrate([cumplida(7, borrada: true)], const {}),
        isEmpty,
      );
    });
  });

  group('retos', () {
    final reto = Challenge(
      id: 'r',
      goalId: 'leer',
      days: 21,
      startedOn: d('2026-01-03'),
    );

    test('rf19.1 solo de 21 o 30 días', () {
      expect(Challenge.lengths, [21, 30]);
    });

    test('rf19.2 un día sin cumplir no suma ni reinicia', () {
      // El 1 de enero es anterior al reto.
      expect(reto.progress(cumplida(13)), 12);
      expect(reto.isComplete(cumplida(13)), isFalse);
      expect(reto.isActive, isTrue);
    });

    test('s91 el primer día cuenta y el avance no pasa del total', () {
      expect(reto.progress(cumplida(2)), 1);
      expect(reto.isComplete(cumplida(22)), isTrue);
      expect(reto.progress(cumplida(40)), 21);
    });

    test('s76 un reto terminado sigue terminado', () {
      final terminado = reto.ended(ChallengeEnding.finished, d('2026-02-20'));
      expect(terminado.isActive, isFalse);
      expect(terminado.progress(cumplida(5)), 21);
      expect(terminado.isComplete(cumplida(5)), isTrue);
    });

    test('rf19.4 un reto dejado conserva lo hecho hasta ese día', () {
      final dejado = reto.ended(ChallengeEnding.left, d('2026-01-07'));
      expect(dejado.isActive, isFalse);
      expect(dejado.progress(cumplida(20)), 3);
    });
  });
}
