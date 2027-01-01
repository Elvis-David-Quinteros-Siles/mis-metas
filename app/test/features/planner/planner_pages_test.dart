import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';

import '../../support/fake_companion.dart';
import '../../support/fake_goals_repository.dart';
import '../../support/fake_planner.dart';
import '../../support/fake_reminders.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  final hoy = d('2026-12-25');
  final maniana = hoy.addDays(1);

  FakeGoalsRepository metas() => FakeGoalsRepository([
    for (final (id, momento) in [
      ('Meditar', DayPart.morning),
      ('Leer', DayPart.afternoon),
      ('Caminar', DayPart.night),
    ])
      TrackedGoal(goalOf(id: id, text: id, dayPart: momento), {
        for (var atras = 1; atras < 3; atras++)
          hoy.addDays(-atras): CheckInStatus.done,
      }),
  ]);

  Future<void> tocar(WidgetTester tester, Finder que) async {
    if (que.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        que,
        100,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(que);
    await tester.pumpAndSettle();
    await tester.tap(que);
    await tester.pumpAndSettle();
  }

  Future<void> abrir(
    WidgetTester tester,
    FakePlanner planes, {
    FakeGoalsRepository? goals,
    FakeCompanionStore? orden,
    FakeReminders? avisos,
    FakePhoneReminders? telefono,
  }) async {
    tester.view
      ..physicalSize = const Size(800, 2600)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      goals ?? metas(),
      planner: planes,
      companionStore: orden,
      reminders: avisos,
      phoneReminders: telefono,
    );
  }

  Future<void> irAPlanes(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Mis metas'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Planes'));
  }

  double alto(WidgetTester tester, String texto) =>
      tester.getTopLeft(find.text(texto)).dy;

  group('en Hoy', () {
    testWidgets('rnf16 sin nada planeado no aparece nada nuevo', (
      tester,
    ) async {
      await abrir(tester, FakePlanner());
      for (final nuevo in ['Tareas', 'Lo primero', 'Cerrar el día']) {
        expect(find.text(nuevo), findsNothing);
      }
    });

    testWidgets('rf31.2 las tareas van debajo de las metas y no cuentan', (
      tester,
    ) async {
      final planes = FakePlanner([
        Task(id: 't', text: 'Pagar la luz', plannedOn: hoy.addDays(-2)),
        const Task(id: 'u', text: 'Ordenar las fotos'),
        const Project(id: 'p', name: 'Mi tesis'),
        ProjectStep(
          id: 's',
          projectId: 'p',
          text: 'Reunir notas',
          position: 1,
          plannedOn: hoy,
        ),
      ]);
      await abrir(tester, planes);
      expect(alto(tester, 'Tareas'), greaterThan(alto(tester, 'Caminar')));
      expect(find.text('Mi tesis'), findsOneWidget);
      // Sin día, no está en Hoy; y nada dice que una venía de antes.
      expect(find.text('Ordenar las fotos'), findsNothing);
      expect(find.textContaining('atras'), findsNothing);
      expect(find.text('2 por hacer'), findsOneWidget);
      await tocar(tester, find.byTooltip('Marcar «Pagar la luz»'));
      await tocar(tester, find.byTooltip('Marcar «Reunir notas»'));
      expect(find.text('Todas listas'), findsOneWidget);
      expect(planes.planner.tasks.first.doneOn, hoy);
      expect(planes.planner.projects.single.done, 1);
      expect(find.textContaining('0 de 3', findRichText: true), findsOneWidget);
      // Sigue ahí hasta terminar el día, y se puede desmarcar.
      await tocar(tester, find.byTooltip('Marcar «Pagar la luz»'));
      expect(planes.planner.tasks.first.isDone, isFalse);
    });

    testWidgets('s140 en un día anterior lo hecho solo se lee', (tester) async {
      final planes = FakePlanner([
        Task(
          id: 't',
          text: 'Pagar la luz',
          plannedOn: hoy.addDays(-1),
          doneOn: hoy.addDays(-1),
        ),
      ]);
      await abrir(tester, planes);
      expect(find.text('Pagar la luz'), findsNothing);
      await tocar(tester, find.text('24'));
      expect(find.text('Pagar la luz'), findsOneWidget);
      await tester.tap(find.byTooltip('Marcar «Pagar la luz»'));
      await tester.pumpAndSettle();
      expect(planes.planner.tasks.single.isDone, isTrue);
      expect(find.text('Agregar una tarea'), findsNothing);
    });

    testWidgets('rf31.4 una fecha especial se ve ese día', (tester) async {
      await abrir(
        tester,
        FakePlanner([
          SpecialDate(
            id: 'f',
            name: 'Cumpleaños de mamá',
            date: d('2020-12-25'),
            yearly: true,
          ),
        ]),
      );
      expect(find.text('Cumpleaños de mamá'), findsOneWidget);
      await tocar(tester, find.text('24'));
      expect(find.text('Cumpleaños de mamá'), findsNothing);
    });

    testWidgets('rf31.7 lo elegido va primero, y solo hoy', (tester) async {
      final planes = FakePlanner([
        Task(id: 't', text: 'Pagar la luz', plannedOn: hoy),
        DayFocus(hoy, const ['t', 'Caminar']),
      ]);
      await abrir(tester, planes);
      expect(alto(tester, 'Pagar la luz'), lessThan(alto(tester, 'Caminar')));
      expect(alto(tester, 'Caminar'), lessThan(alto(tester, 'Meditar')));
      expect(find.text('Tareas'), findsNothing);
      await tocar(tester, find.byTooltip('Marcar «Pagar la luz»'));
      expect(planes.planner.tasks.single.isDone, isTrue);
      expect(alto(tester, 'Pagar la luz'), lessThan(alto(tester, 'Caminar')));
      await tocar(tester, find.text('24'));
      expect(find.text('Lo primero'), findsNothing);
    });

    testWidgets('s116 el orden de la IA manda sobre lo elegido', (
      tester,
    ) async {
      final orden = FakeCompanionStore()
        ..order = DayOrder(hoy, const [
          DayStep('Leer'),
          DayStep('Caminar'),
          DayStep('Meditar'),
        ]);
      await abrir(
        tester,
        FakePlanner([
          Task(id: 't', text: 'Pagar la luz', plannedOn: hoy),
          DayFocus(hoy, const ['t', 'Caminar']),
        ]),
        orden: orden,
      );
      expect(find.text('Lo primero'), findsNothing);
      expect(alto(tester, 'Leer'), lessThan(alto(tester, 'Caminar')));
      expect(
        alto(tester, 'Pagar la luz'),
        greaterThan(alto(tester, 'Meditar')),
      );
    });

    testWidgets('rf31.2 sin metas también se ven las tareas', (tester) async {
      await abrir(
        tester,
        FakePlanner([Task(id: 't', text: 'Pagar la luz', plannedOn: hoy)]),
        goals: FakeGoalsRepository(),
      );
      await tocar(tester, find.byTooltip('Marcar «Pagar la luz»'));
      expect(find.text('Todas listas'), findsOneWidget);
    });
  });

  group('agregar', () {
    testWidgets('s136 «+» pregunta qué, y lleva a cada cosa', (tester) async {
      await abrir(tester, FakePlanner());
      for (final (que, destino) in [
        ('Meta grande', 'Nueva meta grande'),
        ('Fecha especial', 'Nueva fecha especial'),
        ('Meta', 'Nueva meta'),
      ]) {
        await tester.tap(find.byTooltip('Agregar'));
        await tester.pumpAndSettle();
        await tocar(tester, find.text(que));
        expect(find.text(destino), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('rf31.1 una tarea se escribe desde Hoy', (tester) async {
      final planes = FakePlanner();
      await abrir(tester, planes);
      await tester.tap(find.byTooltip('Agregar'));
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Tarea'));
      await tester.enterText(find.byType(TextField), 'Llamar');
      await tocar(tester, find.text('Guardar'));
      expect(planes.planner.tasks.single.plannedOn, hoy);
      expect(find.text('Llamar'), findsOneWidget);
      // Tocar su texto la cambia o la quita.
      await tocar(tester, find.text('Llamar'));
      await tocar(tester, find.text('Algún día'));
      await tocar(tester, find.text('Guardar'));
      expect(planes.planner.tasks.single.plannedOn, isNull);
      expect(find.text('Llamar'), findsNothing);
    });

    testWidgets('rf31.1 también desde Tu mes', (tester) async {
      final planes = FakePlanner();
      await abrir(tester, planes);
      await tocar(tester, find.text('Tu mes'));
      await tester.tap(find.byTooltip('Agregar'));
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Tarea'));
      await tester.enterText(find.byType(TextField), 'Llamar');
      await tocar(tester, find.text('Guardar'));
      expect(planes.planner.tasks, hasLength(1));
      expect(find.text('Tarea guardada.'), findsOneWidget);
    });
  });

  group('preparar mañana', () {
    testWidgets('rf31.6 se eligen hasta 3, y se guardan al tocarlas', (
      tester,
    ) async {
      final planes = FakePlanner([
        Task(id: 't', text: 'Llamar', plannedOn: maniana),
        Task(id: 'u', text: 'Pasado', plannedOn: hoy.addDays(2)),
      ]);
      await abrir(tester, planes);
      await tocar(tester, find.text('Cerrar el día'));
      await tocar(tester, find.text('Preparar mañana'));
      expect(find.text('sábado 26 de diciembre'), findsOneWidget);
      expect(find.text('Pasado'), findsNothing);
      for (final que in ['Llamar', 'Leer', 'Meditar']) {
        await tocar(tester, find.byTooltip('Elegir «$que»'));
      }
      expect(planes.planner.focusOn(maniana), ['t', 'Leer', 'Meditar']);
      expect(
        find.text('Ya están las 3. Quita una si quieres cambiarla.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Elegir «Caminar»'));
      await tester.pumpAndSettle();
      expect(planes.planner.focusOn(maniana), hasLength(3));
      await tocar(tester, find.byTooltip('Quitar «Leer»'));
      await tocar(tester, find.byTooltip('Elegir «Caminar»'));
      expect(planes.planner.focusOn(maniana), ['t', 'Meditar', 'Caminar']);
      await tocar(tester, find.text('Listo, a descansar'));
      await tocar(tester, find.text('Listo'));
      expect(find.text('viernes, 25 de diciembre'), findsOneWidget);
      // No cambia lo de hoy.
      expect(find.text('Lo primero'), findsNothing);
    });

    testWidgets('rf31.6 desde ahí se agregan tareas para mañana', (
      tester,
    ) async {
      final planes = FakePlanner();
      await abrir(tester, planes);
      await irAPlanes(tester);
      await tocar(tester, find.text('Preparar mañana'));
      await tocar(tester, find.text('Agregar una tarea'));
      await tester.enterText(find.byType(TextField), 'Llamar');
      await tocar(tester, find.text('Guardar'));
      expect(planes.planner.tasks.single.plannedOn, maniana);
      expect(find.byTooltip('Elegir «Llamar»'), findsOneWidget);
    });
  });

  group('en Planes', () {
    testWidgets('rf31.1 las tareas van por día, y las hechas aparte', (
      tester,
    ) async {
      final planes = FakePlanner([
        Task(id: '1', text: 'De hoy', plannedOn: hoy),
        Task(id: '2', text: 'De mañana', plannedOn: maniana),
        Task(id: '3', text: 'De enero', plannedOn: d('2027-01-10')),
        const Task(id: '4', text: 'Sin día'),
        Task(id: '5', text: 'Hecha', doneOn: hoy.addDays(-3)),
      ]);
      await abrir(tester, planes);
      await irAPlanes(tester);
      expect(alto(tester, 'De hoy'), lessThan(alto(tester, 'De mañana')));
      expect(alto(tester, 'De mañana'), lessThan(alto(tester, 'De enero')));
      expect(alto(tester, 'De enero'), lessThan(alto(tester, 'Sin día')));
      expect(find.text('10 de enero'), findsOneWidget);
      expect(find.text('Hecha'), findsNothing);
      await tocar(tester, find.text('Hechas (1)'));
      expect(find.text('Hecha'), findsOneWidget);
      await tocar(tester, find.text('Poner día'));
      await tocar(tester, find.text('Mañana').last);
      await tocar(tester, find.text('Guardar'));
      expect(planes.planner.tasks[3].plannedOn, maniana);
      await tocar(tester, find.text('De hoy'));
      await tocar(tester, find.text('Quitar la tarea'));
      await tocar(tester, find.text('Quitar la tarea').last);
      expect(planes.planner.tasks, hasLength(4));
    });

    testWidgets('rf31.4 las fechas van por la que llega antes', (tester) async {
      await abrir(
        tester,
        FakePlanner([
          SpecialDate(
            id: '1',
            name: 'Ya pasó',
            date: d('2026-11-01'),
            yearly: false,
          ),
          SpecialDate(
            id: '2',
            name: 'Boda de Ana',
            date: d('2027-02-20'),
            yearly: false,
          ),
          SpecialDate(
            id: '3',
            name: 'Mamá',
            date: d('2020-12-25'),
            yearly: true,
          ),
        ]),
      );
      await irAPlanes(tester);
      expect(alto(tester, 'Mamá'), lessThan(alto(tester, 'Boda de Ana')));
      expect(alto(tester, 'Boda de Ana'), lessThan(alto(tester, 'Ya pasó')));
      expect(find.text('En 57 días'), findsOneWidget);
      expect(find.text('Hoy · cada año'), findsOneWidget);
    });
  });

  group('fecha especial', () {
    Future<void> nueva(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Agregar'));
      await tester.pumpAndSettle();
      await tocar(tester, find.text('Fecha especial'));
    }

    testWidgets('rf31.4 se crea con nombre, día y recuerdo', (tester) async {
      final planes = FakePlanner();
      await abrir(tester, planes);
      await nueva(tester);
      await tocar(tester, find.text('Guardar'));
      expect(find.text('Elige el día.'), findsOneWidget);
      await tocar(tester, find.text('Elegir el día'));
      await tocar(tester, find.text('31'));
      await tocar(tester, find.text('ACEPTAR'));
      await tocar(tester, find.text('Guardar'));
      expect(find.text('Escribe un nombre.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Aniversario');
      await tocar(tester, find.text('Se repite cada año'));
      await tocar(tester, find.text('7 días antes'));
      // Faltan 6 días: el recuerdo es el del año que viene.
      expect(
        find.textContaining('24 de diciembre de 2027, a las 7:40'),
        findsOneWidget,
      );
      await tocar(tester, find.text('1 día antes'));
      expect(
        find.textContaining('30 de diciembre, a las 7:40'),
        findsOneWidget,
      );
      await tocar(tester, find.text('Guardar'));
      final fecha = planes.planner.dates.single;
      expect(
        (fecha.name, fecha.date, fecha.yearly, fecha.remindBefore),
        ('Aniversario', d('2026-12-31'), true, 1),
      );
    });

    testWidgets('s117 con el aviso apagado lo dice, y se puede encender', (
      tester,
    ) async {
      final avisos = FakeReminders()
        ..settings = const ReminderSettings(morningEnabled: false);
      await abrir(tester, FakePlanner(), avisos: avisos);
      await nueva(tester);
      await tocar(tester, find.text('Elegir el día'));
      await tocar(tester, find.text('31'));
      await tocar(tester, find.text('ACEPTAR'));
      expect(find.textContaining('está apagado'), findsOneWidget);
      await tocar(tester, find.text('Encender el aviso'));
      expect(avisos.settings.morningEnabled, isTrue);
      expect(find.textContaining('a las 7:40'), findsOneWidget);
      await tocar(tester, find.text('No'));
      expect(find.textContaining('a las 7:40'), findsNothing);
    });

    testWidgets('s117 también si Android no deja avisar', (tester) async {
      final telefono = FakePhoneReminders()..allowed = false;
      await abrir(
        tester,
        FakePlanner(),
        avisos: FakeReminders()..offered = true,
        telefono: telefono,
      );
      await nueva(tester);
      await tocar(tester, find.text('Encender el aviso'));
      expect(telefono.requests, 1);
      expect(find.text('Encender el aviso'), findsNothing);
    });

    testWidgets('rf31.5 si el recuerdo ya no llega a tiempo, se dice', (
      tester,
    ) async {
      await abrir(
        tester,
        FakePlanner([
          SpecialDate(
            id: 'f',
            name: 'Boda',
            date: maniana,
            yearly: false,
            remindBefore: 7,
          ),
        ]),
      );
      await irAPlanes(tester);
      await tocar(tester, find.text('Boda'));
      expect(find.textContaining('ya no llega a tiempo'), findsOneWidget);
    });

    testWidgets('rf31.4 se cambia y se elimina', (tester) async {
      final planes = FakePlanner([
        SpecialDate(id: 'f', name: 'Mamá', date: d('2020-03-04'), yearly: true),
      ]);
      await abrir(tester, planes);
      await irAPlanes(tester);
      await tocar(tester, find.text('Mamá'));
      await tester.enterText(find.byType(TextField), 'Papá');
      await tocar(tester, find.text('Guardar'));
      expect(planes.planner.dates.single.name, 'Papá');
      // Sin tocar el día, conserva el de la primera vez.
      expect(planes.planner.dates.single.date, d('2020-03-04'));
      await tocar(tester, find.text('Papá'));
      await tocar(tester, find.text('Eliminar la fecha'));
      await tocar(tester, find.text('Eliminar la fecha').last);
      expect(planes.planner.dates, isEmpty);
    });
  });
}
