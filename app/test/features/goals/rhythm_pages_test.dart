import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/presentation/goal_tile.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

/// Los tres ritmos en el formulario, en Hoy y en el detalle (RF-27 a RF-29).
/// Hoy es viernes 2026-12-25; la semana empezó el lunes 21.
void main() {
  const consejo =
      'Si quieres dejar el alcohol, una medicina u otra sustancia, hazlo con '
      'un profesional de la salud. Así es más seguro.';

  Map<String, CheckInStatus> hechos(List<String> dias) => {
    for (final dia in dias) dia: CheckInStatus.done,
  };

  TrackedGoal meta(Goal goal, List<String> dias) => TrackedGoal(goal, {
    for (final MapEntry(:key, :value) in hechos(dias).entries) d(key): value,
  });

  Future<void> tocar(WidgetTester tester, Finder que) async {
    await tester.ensureVisible(que);
    await tester.pumpAndSettle();
    await tester.tap(que);
    await tester.pumpAndSettle();
  }

  Future<void> nueva(WidgetTester tester, String texto) async {
    await tester.tap(find.byTooltip('Nueva meta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, texto);
    await tester.pumpAndSettle();
  }

  group('veces por semana', () {
    testWidgets('rf27.1 se eligen de 1 a 6 veces en lugar de días', (
      tester,
    ) async {
      final repositorio = FakeGoalsRepository();
      await pumpApp(tester, repositorio);
      await nueva(tester, 'Nadar');
      await tocar(tester, find.text('Veces por semana'));
      expect(find.text('3 veces por semana'), findsOneWidget);
      expect(
        find.text('Cualquier día te sirve. La semana empieza el lunes.'),
        findsOneWidget,
      );
      expect(find.byType(FilterChip), findsNothing);

      final mas = find.byTooltip('Más: Veces por semana');
      final menos = find.byTooltip('Menos: Veces por semana');
      bool activo(Finder boton) =>
          tester
              .widget<IconButton>(
                find.ancestor(of: boton, matching: find.byType(IconButton)),
              )
              .onPressed !=
          null;
      for (var i = 0; i < 3; i++) {
        await tocar(tester, mas);
      }
      expect(find.text('6 veces por semana'), findsOneWidget);
      expect(activo(mas), isFalse);
      for (var i = 0; i < 5; i++) {
        await tocar(tester, menos);
      }
      expect(find.text('1 vez por semana'), findsOneWidget);
      expect(activo(menos), isFalse);

      await tocar(tester, find.text('Guardar'));
      expect(repositorio.goals.single.goal.plannedRhythm.weeklyTimes, 1);
      expect(find.text('0 de 1 esta semana'), findsOneWidget);
    });

    testWidgets('rf27.7 al editar dice desde cuándo vale', (tester) async {
      await pumpApp(
        tester,
        FakeGoalsRepository([meta(goalOf(text: 'Nadar'), const [])]),
      );
      await tocar(tester, find.byTooltip('Ver «Nadar»'));
      await tocar(tester, find.byTooltip('Editar'));
      await tocar(tester, find.text('Veces por semana'));
      const aviso =
          'El cambio empieza el lunes 28 de diciembre. '
          'Hasta entonces sigue como está.';
      expect(find.text(aviso), findsOneWidget);
      await tocar(tester, find.text('Días fijos'));
      expect(find.text(aviso), findsNothing);
    });

    testWidgets('rf27.2 al completarla pasa a su grupo y se puede seguir', (
      tester,
    ) async {
      final repositorio = FakeGoalsRepository([
        meta(goalOf(text: 'Nadar', weeklyTimes: 3), ['2026-12-21']),
        meta(goalOf(id: 'correr', text: 'Correr', weeklyTimes: 2), [
          '2026-12-21',
          '2026-12-23',
        ]),
      ]);
      await pumpApp(tester, repositorio);
      expect(find.text('1 de 3 esta semana'), findsOneWidget);
      expect(find.text('Listas esta semana'), findsOneWidget);
      expect(
        find.text('2 de 2 esta semana. Puedes seguir si quieres.'),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('Correr')).dy,
        greaterThan(tester.getTopLeft(find.text('Listas esta semana')).dy),
      );

      await tocar(tester, find.text('Correr'));
      expect(
        repositorio.goals.last.statusOn(d('2026-12-25')),
        CheckInStatus.done,
      );
    });

    testWidgets('rf27.3 el detalle cuenta semanas y la semana de ahora', (
      tester,
    ) async {
      await pumpApp(
        tester,
        FakeGoalsRepository([
          meta(goalOf(text: 'Nadar', weeklyTimes: 2), [
            '2026-12-08',
            '2026-12-10',
            '2026-12-15',
            '2026-12-17',
            '2026-12-22',
          ]),
        ]),
      );
      expect(find.text('2 semanas seguidas'), findsOneWidget);
      await tocar(tester, find.byTooltip('Ver «Nadar»'));
      expect(find.text('2 veces por semana'), findsWidgets);
      expect(find.text('1 de 2 esta semana'), findsOneWidget);
      expect(
        find.text('Cualquier día hasta el domingo te sirve.'),
        findsOneWidget,
      );
      await scrollTo(tester, find.text('Racha'));
      expect(find.text('2 semanas'), findsWidgets);
    });
  });

  group('hábitos para dejar', () {
    testWidgets('rf28.5 el consejo se ve siempre, escriba lo que escriba', (
      tester,
    ) async {
      final repositorio = FakeGoalsRepository();
      await pumpApp(tester, repositorio);
      await tester.tap(find.byTooltip('Nueva meta'));
      await tester.pumpAndSettle();
      expect(find.text(consejo), findsNothing);
      await tocar(tester, find.text('Dejar algo'));
      expect(find.text('¿Qué quieres dejar?'), findsOneWidget);
      expect(find.text(consejo), findsOneWidget);
      for (final texto in ['Comer dulces', 'Fumar', '']) {
        await tester.enterText(find.byType(TextField).first, texto);
        await tester.pumpAndSettle();
        expect(find.text(consejo), findsOneWidget);
      }
      // RF-28.4: sin cantidad, duración, versión mínima ni veces por semana.
      expect(find.text('Veces por semana'), findsNothing);
      await tocar(tester, find.text('Más detalles'));
      expect(find.text('¿Cómo la cuentas?'), findsNothing);
      expect(find.text('Subir poco a poco'), findsNothing);

      await tester.enterText(find.byType(TextField).first, 'Comer dulces');
      await tocar(tester, find.text('Guardar'));
      final creada = repositorio.goals.single.goal.details;
      expect(creada.quitting, isTrue);
      expect(creada.measure, isNull);
    });

    testWidgets('rf28.1 «Hoy lo logré» marca y no regaña', (tester) async {
      final repositorio = FakeGoalsRepository([
        meta(goalOf(text: 'Comer dulces', quitting: true), [
          '2026-12-20',
          '2026-12-24',
        ]),
      ]);
      await pumpApp(tester, repositorio);
      expect(find.text('Para dejar · 2 días logrados'), findsOneWidget);
      await tocar(tester, find.text('Hoy lo logré'));
      expect(find.text('Para dejar · 3 días logrados'), findsOneWidget);
      expect(find.text('Un día más. ¡Bien!'), findsOneWidget);
      expect(find.text('Hoy lo logré'), findsNothing);
    });

    testWidgets('rf28.3 el detalle muestra el total antes que la racha', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(800, 2000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repositorio = FakeGoalsRepository([
        meta(goalOf(text: 'Comer dulces', quitting: true), [
          '2026-12-10',
          '2026-12-23',
          '2026-12-24',
        ]),
      ]);
      await pumpApp(tester, repositorio);
      await tocar(tester, find.byTooltip('Ver «Comer dulces»'));
      expect(find.text('Hábito para dejar'), findsOneWidget);
      await scrollTo(tester, find.text('Seguidos'));
      expect(
        tester.getTopLeft(find.text('días logrados')).dy,
        lessThan(tester.getTopLeft(find.text('Seguidos')).dy),
      );
      expect(find.text('2 días'), findsWidgets);
      await scrollTo(tester, find.text('Hoy lo logré'));
      expect(
        find.text('Un día sin marcar no dice nada malo: solo queda en blanco.'),
        findsOneWidget,
      );
      await tocar(tester, find.text('Hoy lo logré'));
      expect(repositorio.goals.single.fulfilledDays, 4);
      expect(find.text('Hoy lo logré'), findsNothing);
    });
  });

  group('subir poco a poco', () {
    TrackedGoal leer({int valor = 10, int dias = 7}) => TrackedGoal(
      goalOf(
        measure: Minutes(valor),
        ramp: Ramp(to: 15, by: 5, since: d('2026-12-10')),
      ),
      {
        for (var i = 1; i <= dias; i++)
          d('2026-12-25').addDays(-i): CheckInStatus.done,
      },
    );

    testWidgets('rf29.1 se elige el final y el aumento', (tester) async {
      final repositorio = FakeGoalsRepository();
      await pumpApp(tester, repositorio);
      await nueva(tester, 'Leer');
      await tocar(tester, find.text('Más detalles'));
      expect(find.text('Subir poco a poco'), findsNothing);
      await tocar(tester, find.text('Tiempo'));
      await tocar(tester, find.text('10'));
      await tocar(tester, find.text('Subir poco a poco'));
      expect(find.text('30 minutos'), findsOneWidget);
      expect(
        find.text(
          'De 10 a 30 minutos, de 5 en 5. Cada 7 días cumplidos te '
          'preguntamos si quieres subir.',
        ),
        findsOneWidget,
      );
      await tocar(tester, find.byTooltip('Más: Hasta'));
      await tocar(tester, find.byTooltip('Menos: De cuánto en cuánto'));
      await tocar(tester, find.text('Guardar'));
      final subida = repositorio.goals.single.goal.details.ramp!;
      expect((subida.to, subida.by), (35, 4));
    });

    testWidgets('rf29.3 «Ahora no» deja todo igual y quita la pregunta', (
      tester,
    ) async {
      final repositorio = FakeGoalsRepository([leer()]);
      await pumpApp(tester, repositorio);
      const pregunta = 'Ya cumpliste 7 días con 10 minutos. ¿Subimos a 15?';
      expect(find.text(pregunta), findsOneWidget);
      await tocar(tester, find.text('Ahora no'));
      expect(find.text(pregunta), findsNothing);
      expect(find.text('Seguimos con 10 minutos.'), findsOneWidget);
      expect(repositorio.goals.single.goal.details.measure, const Minutes(10));
    });

    testWidgets('rf29.2 solo cambia al aceptar', (tester) async {
      final repositorio = FakeGoalsRepository([
        TrackedGoal(
          goalOf(
            measure: const Minutes(10),
            ramp: Ramp(to: 30, by: 5, since: d('2026-12-10')),
          ),
          leer().statuses,
        ),
      ]);
      await pumpApp(tester, repositorio);
      await tocar(tester, find.text('Subir a 15'));
      expect(find.text('Desde hoy son 15 minutos.'), findsOneWidget);
      expect(repositorio.goals.single.goal.details.measure, const Minutes(15));
    });

    testWidgets('rf29.5 el valor final se celebra', (tester) async {
      await pumpApp(tester, FakeGoalsRepository([leer()]));
      await tocar(tester, find.text('Subir a 15'));
      expect(find.text('¡Llegaste a 15 minutos!'), findsOneWidget);
      expect(
        find.text('Subiste a tu ritmo, paso a paso. Aquí te quedas.'),
        findsOneWidget,
      );
      await tocar(tester, find.text('Seguir'));
      expect(find.byType(GoalTile), findsOneWidget);
      expect(find.text('Subir a 15'), findsNothing);
    });

    testWidgets('rf29.4 desde el detalle se baja', (tester) async {
      final repositorio = FakeGoalsRepository([leer(dias: 3)]);
      await pumpApp(tester, repositorio);
      await tocar(tester, find.byTooltip('Ver «Leer»'));
      expect(
        find.text('3 de 7 días cumplidos. Después te proponemos 15 minutos.'),
        findsOneWidget,
      );
      expect(find.text('Hasta 15 minutos, de 5 en 5.'), findsOneWidget);
      await tocar(tester, find.text('Bajar a 5 minutos'));
      expect(find.text('Desde hoy son 5 minutos.'), findsOneWidget);
      expect(repositorio.goals.single.goal.details.measure, const Minutes(5));
    });
  });

  testWidgets('rnf03 el lector de pantalla dice el avance de la semana', (
    tester,
  ) async {
    final accesible = tester.ensureSemantics();
    await pumpApp(
      tester,
      FakeGoalsRepository([
        meta(goalOf(text: 'Nadar', weeklyTimes: 3), ['2026-12-21']),
      ]),
    );
    final datos = tester.getSemantics(find.text('Nadar')).getSemanticsData();
    expect(datos.label, contains('1 de 3 esta semana'));
    expect(datos.hasAction(SemanticsAction.tap), isTrue);
    accesible.dispose();
  });
}
