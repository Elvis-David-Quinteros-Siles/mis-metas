import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';
import 'package:mismetas/features/today/domain/welcome_back.dart';

import '../../support/goals.dart';

const hecho = CheckInStatus.done;
const nada = CheckInStatus.none;

void main() {
  // El 24 de diciembre de 2026 es jueves.
  final jueves = d('2026-12-24');
  final lunes = d('2026-12-21');
  final martes = d('2026-12-22');
  final miercoles = d('2026-12-23');

  TrackedGoal meta(
    Map<LocalDate, CheckInStatus> registros, {
    Set<LocalDate> descansos = const {},
    Set<LocalDate> noPuedo = const {},
    String desde = '2026-12-21',
    LocalDate? reinicio,
  }) => TrackedGoal(
    goalOf(createdOn: desde, restartedOn: reinicio),
    registros,
    skipped: noPuedo,
    restDays: descansos,
  );

  group('descanso y «hoy no puedo»', () {
    for (final (nombre, descansos, noPuedo) in [
      ('un descanso', {miercoles}, <LocalDate>{}),
      ('«hoy no puedo»', <LocalDate>{}, {miercoles}),
    ]) {
      test('rf16.3 el ejemplo: $nombre no rompe la racha ni la aumenta', () {
        final m = meta(
          {lunes: hecho, martes: hecho, jueves: hecho},
          descansos: descansos,
          noPuedo: noPuedo,
        );
        expect(m.streak(jueves), 3);
        expect(m.isDueOn(miercoles), isFalse);
      });
    }

    test('rf16.3 no cuentan para el rescate', () {
      final m = meta({lunes: hecho}, descansos: {martes}, noPuedo: {miercoles});
      expect(m.needsRescue(jueves), isFalse);
      expect(meta({lunes: hecho}).needsRescue(jueves), isTrue);
    });

    test('rf16.3 una meta que hoy no toca no pide rescate', () {
      expect(meta({}, descansos: {jueves}).needsRescue(jueves), isFalse);
      expect(meta({}, noPuedo: {jueves}).needsRescue(jueves), isFalse);
    });

    test('rf16.7 lo ya cumplido sigue contando', () {
      final m = meta({lunes: hecho, martes: hecho}, descansos: {martes});
      expect(m.isDueOn(martes), isTrue);
      expect(m.streak(martes), 2);
    });

    test('rf16.4 un descanso o «hoy no puedo» no queda pendiente', () {
      final libre = meta({}, noPuedo: {jueves});
      final otra = meta({});
      expect(WelcomeBack.suggestion([libre, otra], jueves), otra);
      expect(WelcomeBack.suggestion([libre], jueves), isNull);
    });
  });

  group('empezar de nuevo', () {
    test('rf16.6 la racha cuenta desde esa fecha', () {
      final m = meta({
        lunes: hecho,
        martes: hecho,
        miercoles: hecho,
      }, reinicio: miercoles);
      expect(m.streak(jueves), 1);
      expect(m.streak(miercoles), 1);
    });

    test('rf16.6 conserva los días cumplidos y la mejor racha', () {
      final m = meta({lunes: hecho, martes: hecho}, reinicio: jueves);
      expect(m.streak(jueves), 0);
      expect(m.bestStreak(jueves), 2);
      expect(m.fulfilledDays, 2);
    });

    test('rf16.6 después de empezar de nuevo no hay rescate por lo viejo', () {
      expect(meta({}, reinicio: jueves).needsRescue(jueves), isFalse);
    });
  });

  group('mejor racha', () {
    test('rf17.1 es la serie más larga, y un descanso no la corta', () {
      final m = meta(
        {
          for (final dia in [1, 2, 4, 5, 8, 9]) d('2026-12-0$dia'): hecho,
        },
        desde: '2026-12-01',
        descansos: {d('2026-12-03')},
      );
      expect(m.bestStreak(jueves), 4);
      expect(m.streak(jueves), 0);
    });

    test('s74 nunca es menor que la actual', () {
      final azar = Random(74);
      for (var i = 0; i < 200; i++) {
        final m = _alAzar(azar, conDescansos: true);
        expect(m.bestStreak(jueves), greaterThanOrEqualTo(m.streak(jueves)));
      }
    });

    test('rf05.3 hoy sin marcar no corta la serie', () {
      final m = meta({martes: hecho, miercoles: hecho});
      expect(m.bestStreak(jueves), 2);
    });
  });

  test('s75 un día cumplido cuenta aunque ya no esté programado', () {
    final m = TrackedGoal(goalOf(days: {1}, createdOn: '2026-12-07'), {
      lunes: hecho,
      martes: CheckInStatus.minimal,
      miercoles: nada,
    });
    expect(m.fulfilledDays, 2);
  });

  test(
    'rnf09 sin descansos ni reinicios, todo es igual que en la versión 1',
    () {
      final azar = Random(1);
      for (var i = 0; i < 500; i++) {
        final m = _alAzar(azar);
        expect(m.streak(jueves), _rachaAnterior(m, jueves), reason: 'caso $i');
        expect(m.needsRescue(jueves), _rescateAnterior(m, jueves));
      }
    },
  );

  group('Hoy', () {
    test('rf16.1 en un descanso no toca nada, salvo lo ya cumplido', () {
      final hecha = meta({jueves: hecho}, descansos: {jueves});
      final libre = meta({}, descansos: {jueves});
      final plan = DayPlan.of([hecha, libre], jueves, today: jueves);
      expect(plan.isRest, isTrue);
      expect((plan.done, plan.total), (1, 1));
      expect(plan.off, [libre]);
    });

    test('rf16.2 «hoy no puedo» queda aparte, para deshacerlo', () {
      final libre = meta({}, noPuedo: {jueves});
      final otra = meta({jueves: hecho});
      final plan = DayPlan.of([libre, otra], jueves, today: jueves);
      expect(plan.isRest, isFalse);
      expect(plan.off, [libre]);
      expect(plan.isComplete, isTrue);
    });
  });

  group('Tu mes', () {
    final diciembre = Month.of(jueves);

    test('rf17.2 el porcentaje no cuenta descansos ni hoy sin marcar', () {
      final m = meta({lunes: hecho}, descansos: {miercoles});
      final mes = MonthSummary.of([m], diciembre, today: jueves);
      // Lunes sí, martes no, miércoles descanso, hoy falta.
      expect((mes.goals.single.done, mes.goals.single.total), (1, 2));
      expect(mes.goals.single.percent, 50);
      expect((mes.done, mes.total, mes.percent), (1, 2, 50));
    });

    test('rf17.2 se redondea hacia abajo, y sin días no hay porcentaje', () {
      final m = meta({lunes: hecho, martes: hecho}, desde: '2026-12-21');
      final mes = MonthSummary.of([m], diciembre, today: jueves);
      expect(mes.goals.single.percent, 66);
      final nueva = meta({}, desde: '2026-12-24');
      expect(
        MonthSummary.of([nueva], diciembre, today: jueves).percent,
        isNull,
      );
    });

    test('rf14.1 la rueda distingue el descanso', () {
      final m = meta({}, descansos: {martes}, noPuedo: {miercoles});
      final marcas = GoalMonth.of(m, 0, diciembre, jueves).marks;
      expect(marcas[21], DayMark.rest);
      expect(marcas[22], DayMark.rest);
      expect(marcas[20], DayMark.open);
    });

    test('rf14.2 un día de sol exige algo cumplido y nada pendiente', () {
      final una = meta({martes: hecho}, noPuedo: {});
      final otra = meta({}, noPuedo: {martes, miercoles});
      final mes = MonthSummary.of([una, otra], diciembre, today: jueves);
      expect(mes.isSunny(22), isTrue);
      final todas = MonthSummary.of([otra], diciembre, today: jueves);
      expect(todas.isSunny(23), isFalse);
    });
  });

  test('rnf01 10 metas con 3 años de registros se calculan enseguida', () {
    final azar = Random(3);
    final hoy = d('2026-12-24');
    final metas = [
      for (var i = 0; i < 10; i++)
        TrackedGoal(
          goalOf(id: 'm$i', createdOn: '2023-12-24'),
          {
            for (var dia = 0; dia < 1095; dia++)
              if (azar.nextInt(10) > 0) hoy.addDays(-dia): hecho,
          },
          restDays: {
            for (var dia = 5; dia < 1095; dia += 30) hoy.addDays(-dia),
          },
        ),
    ];
    final reloj = Stopwatch()..start();
    weekOf(metas, hoy);
    for (final m in metas) {
      m
        ..streak(hoy)
        ..bestStreak(hoy);
    }
    // En un teléfono es más lento: aquí se deja mucho margen.
    expect(reloj.elapsedMilliseconds, lessThan(250));
  });
}

TrackedGoal _alAzar(Random azar, {bool conDescansos = false}) {
  final desde = d('2026-11-24');
  final fechas = [for (var i = 0; i < 31; i++) desde.addDays(i)];
  Set<LocalDate> algunas(int de) =>
      conDescansos ? {...fechas.where((_) => azar.nextInt(de) == 0)} : const {};
  final dias = {
    for (var dia = 1; dia <= 7; dia++)
      if (azar.nextInt(3) > 0) dia,
  };
  return TrackedGoal(
    goalOf(
      days: dias.isEmpty ? {4} : dias,
      createdOn: '$desde',
      restartedOn: conDescansos && azar.nextBool()
          ? fechas[azar.nextInt(31)]
          : null,
    ),
    {
      for (final fecha in fechas)
        if (azar.nextInt(4) > 0) fecha: CheckInStatus.values[azar.nextInt(3)],
    },
    skipped: algunas(6),
    restDays: algunas(8),
  );
}

/// La regla de la versión 1, copiada para compararla.
int _rachaAnterior(TrackedGoal m, LocalDate hoy) {
  var racha = m.goal.isScheduledOn(hoy) && m.isFulfilledOn(hoy) ? 1 : 0;
  for (final fecha in _programadosAntes(m, hoy)) {
    if (!m.isFulfilledOn(fecha)) break;
    racha++;
  }
  return racha;
}

bool _rescateAnterior(TrackedGoal m, LocalDate hoy) {
  if (m.isFulfilledOn(hoy)) return false;
  final ultimos = _programadosAntes(m, hoy).take(2).toList();
  return ultimos.length == 2 && !ultimos.any(m.isFulfilledOn);
}

Iterable<LocalDate> _programadosAntes(TrackedGoal m, LocalDate hoy) sync* {
  for (
    var fecha = hoy.addDays(-1);
    fecha >= m.goal.createdOn;
    fecha = fecha.addDays(-1)
  ) {
    if (m.goal.isScheduledOn(fecha)) yield fecha;
  }
}
