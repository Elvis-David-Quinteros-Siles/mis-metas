import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/planner/domain/day_agenda.dart';
import 'package:mismetas/features/planner/domain/planner.dart';

import '../../support/goals.dart';

/// RF-30 y RF-31: qué se ve cada día.
void main() {
  final hoy = d('2027-01-06');
  final ayer = hoy.addDays(-1);
  final maniana = hoy.addDays(1);

  Task tarea(String id, {String? para, String? hecha}) => Task(
    id: id,
    text: id,
    plannedOn: para == null ? null : d(para),
    doneOn: hecha == null ? null : d(hecha),
  );
  ProjectStep paso(String id, int lugar, {String? para, String? hecho}) =>
      ProjectStep(
        id: id,
        projectId: 'p',
        text: id,
        position: lugar,
        plannedOn: para == null ? null : d(para),
        doneOn: hecho == null ? null : d(hecho),
      );
  List<String> visto(List<PlannerItem> cosas, [String fecha = '2027-01-06']) =>
      [
        for (final e in DayAgenda.of(
          Planner.of(cosas),
          d(fecha),
          today: hoy,
        ).entries)
          e.id,
      ];

  group('tareas', () {
    test('rf31.2 se ven en su día, y sin fecha no aparecen en Hoy', () {
      final tareas = [
        tarea('hoy', para: '$hoy'),
        tarea('mañana', para: '$maniana'),
        tarea('algún día'),
      ];
      expect(visto(tareas), ['hoy']);
      expect(visto(tareas, '$maniana'), ['hoy', 'mañana']);
    });

    test('rf31.3 sin hacer pasa de día, también al cambiar de año', () {
      final tareas = [
        tarea('b', para: '2026-12-31'),
        tarea('a', para: '2026-12-30'),
        tarea('c', para: '$hoy'),
      ];
      expect(visto(tareas), ['a', 'b', 'c']);
      // No queda nada pendiente en los días anteriores.
      expect(visto(tareas, '2026-12-31'), isEmpty);
    });

    test('s132 hecha se ve hasta terminar ese día', () {
      final tareas = [
        tarea('ayer', para: '$ayer', hecha: '$ayer'),
        tarea('hoy', para: '$ayer', hecha: '$hoy'),
        tarea('antes de tiempo', para: '$maniana', hecha: '$hoy'),
        tarea('algún día', hecha: '$hoy'),
      ];
      expect(visto(tareas), ['hoy']);
      expect(visto(tareas, '$ayer'), ['ayer']);
      expect(visto(tareas, '$maniana'), isEmpty);
    });
  });

  group('metas grandes', () {
    const mudanza = Project(id: 'p', name: 'Mudarme');

    test('rf30.2 el avance y cuál sigue, en su orden', () {
      final meta = Planner.of([
        mudanza,
        paso('c', 30),
        paso('b', 20),
        paso('a', 10, hecho: '$ayer'),
        paso('b2', 20),
      ]).projects.single;
      expect(meta.steps.map((s) => s.id), ['a', 'b', 'b2', 'c']);
      expect((meta.done, meta.steps.length), (1, 4));
      expect(meta.next!.id, 'b');
      expect(meta.isReady, isFalse);
    });

    test('rf30.5 con todo hecho falta que la persona la termine', () {
      final pasos = [paso('a', 1, hecho: '$ayer'), paso('b', 2, hecho: '$hoy')];
      final lista = Planner.of([mudanza, ...pasos]).projects.single;
      expect(lista.next, isNull);
      expect(lista.isReady, isTrue);
      final terminada = Planner.of([mudanza.finished(hoy), ...pasos])
          .projects
          .single;
      expect(terminada.isReady, isFalse);
      expect(terminada.project.isFinished, isTrue);
      expect(Planner.of([mudanza]).projects.single.isReady, isFalse);
    });

    test('rf30.3 un paso con fecha se ve con las tareas', () {
      final cosas = [
        mudanza,
        paso('a', 1),
        paso('b', 2, para: '$ayer'),
        tarea('t', para: '$hoy'),
      ];
      expect(visto(cosas), ['b', 't']);
      final agenda = DayAgenda.of(Planner.of(cosas), hoy, today: hoy);
      expect((agenda.entries.first as StepEntry).project.name, 'Mudarme');
      // De una meta terminada no queda nada por hacer.
      expect(visto([mudanza.finished(ayer), ...cosas.skip(1)]), ['t']);
      // Un paso puede llegar antes que su meta grande.
      expect(visto(cosas.skip(1).toList()), ['t']);
    });

    test('rf30.4 pasada la fecha final se puede ofrecer otra', () {
      final conFecha = Project(id: 'p', name: 'Mudarme', dueOn: ayer);
      expect(conFecha.needsNewDate(ayer), isFalse);
      expect(conFecha.needsNewDate(hoy), isTrue);
      expect(conFecha.finished(hoy).needsNewDate(hoy), isFalse);
      expect(mudanza.needsNewDate(hoy), isFalse);
    });
  });

  group('fechas especiales', () {
    SpecialDate fecha(String dia, {bool cadaAnio = true, int? antes}) =>
        SpecialDate(
          id: dia,
          name: 'Cumpleaños',
          date: d(dia),
          yearly: cadaAnio,
          remindBefore: antes,
        );

    test('rf31.4 se ve ese día, una vez o cada año', () {
      final cumple = fecha('1960-01-06');
      expect(cumple.isOn(hoy), isTrue);
      expect(cumple.isOn(maniana), isFalse);
      expect(fecha('2026-01-06', cadaAnio: false).isOn(hoy), isFalse);
      expect(fecha('2027-01-06', cadaAnio: false).isOn(hoy), isTrue);
      // No antes de la primera.
      expect(fecha('2028-01-06').isOn(hoy), isFalse);
      expect(DayAgenda.of(Planner.of([cumple]), hoy, today: hoy).dates, [
        cumple,
      ]);
    });

    test('s112 el 29 de febrero aparece el 28 si no es bisiesto', () {
      final bisiesta = fecha('2024-02-29');
      expect(bisiesta.isOn(d('2027-02-28')), isTrue);
      expect(bisiesta.isOn(d('2027-03-01')), isFalse);
      expect(bisiesta.isOn(d('2028-02-28')), isFalse);
      expect(bisiesta.isOn(d('2028-02-29')), isTrue);
      expect(bisiesta.nextFrom(d('2027-03-01')), d('2028-02-29'));
      expect(bisiesta.nextFrom(d('2028-03-01')), d('2029-02-28'));
    });

    test('rf31.4 la próxima vez', () {
      expect(fecha('1960-01-06').nextFrom(hoy), hoy);
      expect(fecha('1960-01-05').nextFrom(hoy), d('2028-01-05'));
      expect(fecha('2030-01-05').nextFrom(hoy), d('2030-01-05'));
      expect(fecha('2027-01-05', cadaAnio: false).nextFrom(hoy), isNull);
    });

    test('rf31.5 el recuerdo llega los días antes que se pidieron', () {
      expect(fecha('1960-01-03', antes: 7).nextReminder(hoy), d('2027-12-27'));
      expect(fecha('1960-01-13', antes: 7).nextReminder(hoy), hoy);
      expect(fecha('1960-01-07', antes: 1).nextReminder(hoy), hoy);
      expect(fecha('1960-01-06', antes: 1).nextReminder(hoy), d('2028-01-05'));
      expect(fecha('1960-01-06', antes: 0).nextReminder(hoy), hoy);
      expect(fecha('1960-01-06').nextReminder(hoy), isNull);
      expect(
        fecha('2027-01-06', cadaAnio: false, antes: 1).nextReminder(hoy),
        isNull,
      );
    });
  });

  test('rf31.7 lo elegido vale solo para su fecha', () {
    final plan = Planner.of([
      DayFocus(maniana, const ['a', 'b']),
    ]);
    expect(plan.focusOn(maniana), ['a', 'b']);
    expect(plan.focusOn(hoy), isEmpty);
  });

  test('rnf15 los textos no salen al escribir un objeto', () {
    for (final cosa in [
      const Project(id: 'p', name: 'Zanahoria', why: 'Zanahoria'),
      const ProjectStep(
        id: 's',
        projectId: 'p',
        text: 'Zanahoria',
        position: 1,
      ),
      const Task(id: 't', text: 'Zanahoria'),
      SpecialDate(id: 'f', name: 'Zanahoria', date: hoy, yearly: true),
    ]) {
      expect('$cosa', isNot(contains('Zanahoria')));
    }
  });
}
