import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  final hoy = d('2026-12-25');
  late FakeGoalsRepository metas;

  Future<void> abrir(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(390, 1300)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    metas = FakeGoalsRepository([
      TrackedGoal(goalOf(createdOn: '2026-12-20'), {
        d('2026-12-23'): CheckInStatus.done,
        d('2026-12-24'): CheckInStatus.done,
      }),
      TrackedGoal(
        goalOf(id: 'caminar', text: 'Caminar', createdOn: '2026-12-20'),
        {hoy: CheckInStatus.done},
      ),
    ]);
    await pumpApp(tester, metas);
  }

  Future<void> tocar(WidgetTester tester, Finder destino) async {
    await tester.tap(destino);
    await tester.pumpAndSettle();
  }

  Finder texto(String t) => find.text(t);

  testWidgets('rf16.1 descansar hoy conserva lo cumplido y se puede quitar', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, texto('¿Un día difícil?'));
    await tocar(tester, texto('Descansar hoy'));
    expect(texto('Día de descanso'), findsOneWidget);
    expect(texto('Hoy descansas. Tu racha te espera.'), findsOneWidget);
    expect(tester.widget<SolScene>(find.byType(SolScene)).mood, SolMood.asleep);
    expect(texto('2 días seguidos'), findsOneWidget);
    expect(metas.goals.last.isFulfilledOn(hoy), isTrue);
    expect(texto('¿Un día difícil?'), findsNothing);

    await tocar(tester, texto('Quitar el descanso'));
    expect(metas.goals.first.restDays, isEmpty);
    expect(texto('1 de 2'), findsOneWidget);
  });

  testWidgets('rf16.1 descansar mañana, y arrepentirse', (tester) async {
    await abrir(tester);
    await tocar(tester, texto('¿Un día difícil?'));
    await tocar(tester, texto('Descansar mañana'));
    expect(metas.goals.first.restDays, {hoy.addDays(1)});
    expect(texto('Mañana descansas. Tampoco habrá avisos.'), findsOneWidget);
    expect(texto('Día de descanso'), findsNothing);

    await tocar(tester, texto('¿Un día difícil?'));
    expect(texto('Descansar mañana'), findsNothing);
    await tocar(tester, texto('Quitar el descanso de mañana'));
    expect(metas.goals.first.restDays, isEmpty);
  });

  testWidgets('rf16.2 «hoy no puedo» aparta una meta y se deshace', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, texto('¿Un día difícil?'));
    // La que ya está cumplida no aparece.
    await tocar(tester, texto('Hoy no puedo'));
    await tocar(tester, texto('Listo'));
    expect(metas.goals.first.skipped, {hoy});
    expect(texto('Hoy no'), findsOneWidget);
    expect(texto('Está bien. La vemos la próxima vez.'), findsOneWidget);
    // Lo que queda está cumplido.
    expect(texto('¡Día de sol!'), findsOneWidget);
    await tocar(tester, texto('Deshacer'));
    expect(metas.goals.first.skipped, isEmpty);
    expect(texto('1 de 2'), findsOneWidget);
  });

  testWidgets('rf16.7 una meta apartada se puede cumplir igual', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, texto('¿Un día difícil?'));
    await tocar(tester, texto('Hoy no puedo'));
    await tocar(tester, texto('Listo'));
    await tocar(tester, texto('Leer'));
    expect(metas.goals.first.isFulfilledOn(hoy), isTrue);
    expect(metas.goals.first.skipped, isEmpty);
  });

  testWidgets('rf16.5 también en los 6 días anteriores', (tester) async {
    await abrir(tester);
    await tocar(tester, texto('22'));
    await tocar(tester, texto('¿Un día difícil?'));
    expect(texto('Descansar mañana'), findsNothing);
    expect(texto('Ese día no pude'), findsNWidgets(2));
    await tocar(tester, texto('Fue un día de descanso'));
    expect(metas.goals.first.restDays, {d('2026-12-22')});
    expect(texto('Hoy descansas. Tu racha te espera.'), findsNothing);
    expect(texto('Quitar el descanso'), findsOneWidget);
  });

  testWidgets('rnf03 el lector de pantalla distingue el descanso', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await abrir(tester);
    await tocar(tester, texto('¿Un día difícil?'));
    await tocar(tester, texto('Descansar hoy'));
    expect(
      find.bySemanticsLabel('viernes, 25 de diciembre, descanso'),
      findsOneWidget,
    );
    final apartada = find.bySemanticsLabel(RegExp('^Leer'));
    expect(
      tester.getSemantics(apartada),
      isSemantics(isChecked: false, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('si no se guarda, lo dice', (tester) async {
    await abrir(tester);
    metas.nextFailure = GoalFailure.storage;
    await tocar(tester, texto('¿Un día difícil?'));
    await tocar(tester, texto('Descansar mañana'));
    expect(texto('No pudimos guardarlo. Inténtalo otra vez.'), findsOneWidget);
    expect(texto('Mañana descansas. Tampoco habrá avisos.'), findsNothing);
  });

  group('en el detalle', () {
    testWidgets('rf16.2 «hoy no puedo» y deshacer', (tester) async {
      await abrir(tester);
      await tocar(tester, find.byTooltip('Ver «Leer»'));
      await tocar(tester, texto('Hoy no puedo'));
      await tocar(tester, texto('Listo'));
      expect(metas.goals.first.skipped, {hoy});
      expect(texto('Hoy no puedo'), findsNothing);
      await tocar(tester, texto('Hoy sí puedo'));
      expect(metas.goals.first.skipped, isEmpty);
    });

    testWidgets('rf16.7 si ya está cumplida no lo ofrece', (tester) async {
      await abrir(tester);
      await tocar(tester, find.byTooltip('Ver «Caminar»'));
      expect(texto('Hoy no puedo'), findsNothing);
    });

    testWidgets('rf16.6 empezar de nuevo pide confirmación', (tester) async {
      await abrir(tester);
      await tocar(tester, find.byTooltip('Ver «Leer»'));
      await tocar(tester, texto('Empezar de nuevo'));
      expect(texto('¿Empezamos de nuevo?'), findsOneWidget);
      await tocar(tester, texto('Ahora no'));
      expect(metas.goals.first.goal.restartedOn, isNull);

      await tocar(tester, texto('Empezar de nuevo'));
      await tocar(tester, texto('Empezar desde hoy'));
      expect(metas.goals.first.goal.restartedOn, hoy);
      expect(metas.goals.first.statuses, hasLength(2));
      expect(
        texto('Empezamos desde hoy. Tu historial sigue aquí.'),
        findsOneWidget,
      );
      // Ya empezó hoy: no hace falta otra vez.
      expect(texto('Empezar de nuevo'), findsNothing);
    });
  });
}
