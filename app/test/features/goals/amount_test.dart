import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';

import '../../support/goals.dart';

const hecho = CheckInStatus.done;
const minimo = CheckInStatus.minimal;
const nada = CheckInStatus.none;

void main() {
  final hoy = d('2026-12-25');
  final ayer = d('2026-12-24');

  group('lo sumado en un día', () {
    const vacio = DayRecord();

    test('rf20.2 al llegar a la cantidad queda cumplida', () {
      final cinco = vacio.add(5, 8);
      expect(cinco, const DayRecord(amount: 5, target: 8));
      expect(cinco.add(3, 8).status, hecho);
    });

    test('rf20.4 al restar vuelve a empezada', () {
      final resta = vacio.add(8, 8).add(-1, 8);
      expect(resta, const DayRecord(amount: 7, target: 8));
    });

    test('rf20.3 el total queda entre 0 y 999', () {
      expect(vacio.add(2, 8).add(-5, 8).amount, 0);
      expect(vacio.add(999, 8).add(5, 8).amount, 999);
    });

    test('rnf10 completar deja la cantidad del día y desmarcar la vacía', () {
      final completa = vacio.add(3, 8).mark(hecho, target: 8);
      expect(completa.amount, 8);
      expect(vacio.add(9, 8).mark(hecho, target: 8).amount, 9);
      expect(completa.mark(nada, target: 8).amount, 0);
    });

    test('s68 la versión mínima conserva lo sumado', () {
      final minima = vacio.add(3, 8).mark(minimo, target: 8);
      expect(minima.amount, 3);
      expect(minima.add(1, 8).status, minimo);
      expect(minima.add(5, 8).status, hecho);
    });

    test('s95 «hoy no puedo» y su deshacer conservan lo sumado', () {
      final omitida = vacio.add(3, 8).mark(nada, skipped: true, target: 8);
      expect(omitida.amount, 3);
      expect(omitida.mark(nada, target: 8).amount, 3);
      expect(omitida.add(1, 8), const DayRecord(amount: 4, target: 8));
    });
  });

  group('cantidad de cada día', () {
    const ocho = Quantity(8, 'vasos');
    TrackedGoal agua(GoalMeasure? medida) => TrackedGoal(
      goalOf(measure: medida),
      const {},
      amounts: {ayer: (amount: 5, target: 8), hoy: (amount: 5, target: 8)},
    );

    test('rf20.6 cambiar la cantidad no modifica los días anteriores', () {
      final diez = agua(const Quantity(10));
      expect(diez.targetOn(ayer, hoy), 8);
      expect(diez.targetOn(hoy, hoy), 10);
      expect(agua(null).targetOn(ayer, hoy), 8);
      expect(agua(null).targetOn(hoy, hoy), isNull);
    });

    test('rf20.4 con avance parcial está empezada, no cumplida', () {
      final m = agua(ocho);
      expect(m.isFulfilledOn(hoy), isFalse);
      expect(m.amountOn(hoy), 5);
      expect(m.amountOn(hoy.addDays(-5)), 0);
    });
  });

  group('formulario', () {
    GoalFailure? fallo(GoalMeasure medida) =>
        GoalDraft(text: 'Agua', measure: medida).failure;

    test('rf20.1 la cantidad va de 2 a 999 y la unidad hasta 20', () {
      for (final bien in [2, 999]) {
        expect(fallo(Quantity(bien)), isNull);
      }
      for (final mal in [0, 1, 1000]) {
        expect(fallo(Quantity(mal)), GoalFailure.targetNotAllowed);
      }
      expect(fallo(Quantity(8, 'a' * 20)), isNull);
      expect(fallo(Quantity(8, 'a' * 21)), GoalFailure.unitTooLong);
    });

    test('rf21.1 la duración va de 1 a 180 minutos', () {
      expect(fallo(const Minutes(1)), isNull);
      expect(fallo(const Minutes(180)), isNull);
      expect(fallo(const Minutes(0)), GoalFailure.minutesNotAllowed);
      expect(fallo(const Minutes(181)), GoalFailure.minutesNotAllowed);
    });

    test('rf20.1 la unidad se guarda sin espacios, o vacía', () {
      const con = GoalDraft(text: 'Agua', measure: Quantity(8, ' vasos '));
      expect(con.details.measure, const Quantity(8, 'vasos'));
      const sin = GoalDraft(text: 'Agua', measure: Quantity(8, ' '));
      expect(sin.details.measure, const Quantity(8));
    });
  });

  group('importantes', () {
    TrackedGoal meta(String id, {bool importante = false, DayPart? momento}) =>
        TrackedGoal(
          goalOf(
            id: id,
            createdOn: '2026-12-25',
            important: importante,
            dayPart: momento ?? DayPart.anytime,
          ),
          const {},
        );

    test('rf22.1 van primero dentro de su momento', () {
      final plan = DayPlan.of(
        [
          meta('a'),
          meta('b', importante: true),
          meta('c', momento: DayPart.morning),
          meta('d', importante: true),
        ],
        hoy,
        today: hoy,
      );
      expect([for (final g in plan.pending) g.goal.id], ['c', 'b', 'd', 'a']);
    });

    test('rf22.2 las metas en rescate van antes', () {
      final rescate = TrackedGoal(goalOf(id: 'r'), const {});
      final plan = DayPlan.of(
        [meta('b', importante: true), rescate],
        hoy,
        today: hoy,
      );
      expect(plan.pending.first.goal.id, 'r');
    });

    test('rf22.1 y s78 como máximo 3, sin contar la que se edita', () {
      final tres = [
        for (final id in ['a', 'b', 'c']) meta(id, importante: true),
      ];
      expect(GoalUseCases.canBeImportant(tres.take(2)), isTrue);
      expect(GoalUseCases.canBeImportant(tres), isFalse);
      expect(
        GoalUseCases.canBeImportant([...tres, meta('d', importante: true)]),
        isFalse,
      );
    });
  });
}
