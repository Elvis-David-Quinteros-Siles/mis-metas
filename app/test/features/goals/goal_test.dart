import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

import '../../support/goals.dart';

const hecho = CheckInStatus.done;
const minimo = CheckInStatus.minimal;
const nada = CheckInStatus.none;

void main() {
  // El 25 de diciembre de 2026 es viernes.
  final hoy = d('2026-12-25');
  final lmv = {1, 3, 5};

  TrackedGoal meta(
    Map<String, CheckInStatus> registros, {
    Set<int>? dias,
    String desde = '2026-12-07',
  }) => TrackedGoal(goalOf(days: dias ?? lmv, createdOn: desde), {
    for (final MapEntry(:key, :value) in registros.entries) d(key): value,
  });

  group('fecha local', () {
    test('rf04.6 suma días entre meses, años y cambios de hora', () {
      expect(d('2026-12-31').addDays(1), d('2027-01-01'));
      expect(d('2028-02-28').addDays(1), d('2028-02-29'));
      expect(d('2026-03-30').addDays(-2), d('2026-03-28'));
      expect(d('2026-12-07').daysUntil(hoy), 18);
      expect(hoy.weekday, DateTime.friday);
      expect(d('0987-01-05').toString(), '0987-01-05');
    });

    test('rf04.6 usa el día del teléfono, no el de UTC', () {
      expect(LocalDate.of(DateTime(2026, 12, 25, 23, 59)), hoy);
      expect(LocalDate.of(DateTime(2026, 12, 26)), hoy.addDays(1));
      expect(hoy.midnight, DateTime(2026, 12, 25));
    });

    test('se compara por orden', () {
      expect(d('2026-12-24') < hoy, isTrue);
      expect(hoy <= hoy, isTrue);
      expect(hoy > d('2026-12-24'), isTrue);
      expect(hoy >= hoy.addDays(1), isFalse);
      expect([hoy, d('2026-01-01')]..sort(), [d('2026-01-01'), hoy]);
    });
  });

  group('racha', () {
    test('rf05 el ejemplo: lunes y miércoles hechos, viernes sin marcar', () {
      final m = meta({'2026-12-21': hecho, '2026-12-23': hecho});
      expect(m.streak(hoy), 2);
    });

    test('rf05.1 los días sin programar no suman ni rompen', () {
      final m = meta({
        '2026-12-21': hecho,
        '2026-12-22': hecho,
        '2026-12-23': hecho,
        '2026-12-25': hecho,
      });
      expect(m.streak(hoy), 3);
    });

    test('rf05.2 la versión mínima cuenta igual', () {
      final m = meta({'2026-12-21': minimo, '2026-12-23': hecho});
      expect(m.streak(hoy), 2);
    });

    test('rf05.3 hoy desmarcado no rompe la racha', () {
      final m = meta({'2026-12-23': hecho, '2026-12-25': nada});
      expect(m.streak(hoy), 1);
    });

    test('rf05.4 un día anterior sin cumplir la termina', () {
      final m = meta({'2026-12-18': hecho, '2026-12-23': hecho});
      expect(m.streak(hoy), 1);
      final n = meta({'2026-12-21': hecho, '2026-12-23': nada});
      expect(n.streak(hoy), 0);
    });

    test('rf05.5 el cambio de días vale desde su fecha', () {
      final antes = meta({
        '2026-12-21': hecho,
        '2026-12-23': hecho,
        '2026-12-24': hecho,
      });
      final m = TrackedGoal(
        antes.goal.reschedule(
          const Rhythm({4, 5}),
          d('2026-12-24'),
          today: d('2026-12-24'),
        ),
        antes.statuses,
      );
      expect(m.streak(hoy), 3);
    });

    test('rf05.6 los días en «Borradas» no rompen la racha', () {
      final base = meta({'2026-12-09': hecho, '2026-12-11': hecho});
      final m = TrackedGoal(
        base.goal
            .deleted(DateTime(2026, 12, 14, 9))
            .restored(
              deletedOn: d('2026-12-14'),
              fulfilledThatDay: false,
              today: hoy,
            ),
        base.statuses,
      );
      expect(m.streak(hoy), 2);
      expect(m.goal.isScheduledOn(d('2026-12-16')), isFalse);
      expect(m.goal.isScheduledOn(hoy), isTrue);
    });
  });

  group('rescate', () {
    test('s01 mira los dos últimos días programados antes de hoy', () {
      expect(meta({'2026-12-18': hecho}).needsRescue(hoy), isTrue);
      expect(meta({'2026-12-23': hecho}).needsRescue(hoy), isFalse);
      expect(meta({'2026-12-21': minimo}).needsRescue(hoy), isFalse);
    });

    test('s01 termina al marcar hoy, completa o mínima', () {
      expect(meta({'2026-12-25': minimo}).needsRescue(hoy), isFalse);
      expect(meta({'2026-12-25': nada}).needsRescue(hoy), isTrue);
    });

    test('s01 una meta nueva no necesita rescate', () {
      expect(meta({}, desde: '2026-12-23').needsRescue(hoy), isFalse);
      expect(meta({}, desde: '2026-12-21').needsRescue(hoy), isTrue);
    });
  });

  group('pausa en «Borradas» (S-26)', () {
    final borrada = goalOf(
      days: lmv,
      createdOn: '2026-12-07',
    ).deleted(DateTime(2026, 12, 14, 9));

    Goal recuperar({required bool cumplida, LocalDate? el, String? borrado}) =>
        borrada.restored(
          deletedOn: d(borrado ?? '2026-12-14'),
          fulfilledThatDay: cumplida,
          today: el ?? hoy,
        );

    test('s26 si ese día se cumplió, la pausa empieza al siguiente', () {
      final g = recuperar(cumplida: true);
      expect(g.isScheduledOn(d('2026-12-14')), isTrue);
      expect(g.isScheduledOn(d('2026-12-16')), isFalse);
    });

    test('s26 recuperar el mismo día no deja pausa', () {
      final g = recuperar(cumplida: false, el: d('2026-12-14'));
      expect(g.schedules, borrada.schedules);
      expect(g.deletedAt, isNull);
    });

    test('s26 la pausa no empieza antes de la creación', () {
      final g = recuperar(cumplida: false, borrado: '2026-12-06');
      expect(g.schedules, [
        Schedule(d('2026-12-07'), const {}),
        Schedule(hoy, lmv),
      ]);
    });

    test('rf08.2 una meta activa no cambia', () {
      final activa = goalOf(days: lmv);
      final igual = activa.restored(
        deletedOn: hoy,
        fulfilledThatDay: false,
        today: hoy,
      );
      expect(igual, activa);
    });
  });

  test('rf08.2 vence al cumplir 30 días borrada', () {
    final momento = DateTime.utc(2026, 11, 1, 12);
    final g = goalOf().deleted(momento);
    expect(
      g.isExpired(momento.add(const Duration(days: 29, hours: 23))),
      false,
    );
    expect(g.isExpired(momento.add(const Duration(days: 30))), isTrue);
    expect(goalOf().isExpired(momento), isFalse);
    expect(g.deleted(DateTime.utc(2027)).deletedAt, momento);
  });

  test('rf03.2 la máscara es la misma que usa el servidor', () {
    expect(Schedule(hoy, const {1}).daysMask, 1);
    expect(Schedule(hoy, const {7}).daysMask, 64);
    expect(Schedule.ofMask(hoy, 17).days, {1, 5});
    expect(Schedule.ofMask(hoy, 0).days, isEmpty);
  });

  test('rf05.5 dos cambios el mismo día dejan el último', () {
    final g = goalOf(days: lmv, createdOn: '2026-12-07')
        .reschedule(const Rhythm({2}), hoy, today: hoy)
        .reschedule(const Rhythm({5}), hoy, today: hoy);
    expect(g.schedules, [
      Schedule(d('2026-12-07'), lmv),
      Schedule(hoy, const {5}),
    ]);
    expect(g.isScheduledOn(d('2026-12-01')), isFalse);
  });
}
