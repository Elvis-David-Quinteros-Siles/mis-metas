import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  final hoy = d('2026-12-25');

  Future<void> tocar(WidgetTester tester, Finder que) async {
    await tester.ensureVisible(que);
    await tester.pumpAndSettle();
    await tester.tap(que);
    await tester.pumpAndSettle();
  }

  Future<void> abrirMeta(WidgetTester tester, FakeGoalsRepository metas) async {
    await pumpApp(tester, metas);
    await tester.tap(find.byTooltip('Mis metas'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Leer'));
  }

  Future<void> pulsarPausar(WidgetTester tester) async {
    await tester.scrollUntilVisible(find.text('Pausar'), 300);
    await tocar(tester, find.text('Pausar'));
  }

  testWidgets('rf26.1 se pausa una semana y se reanuda antes', (tester) async {
    final metas = FakeGoalsRepository([
      TrackedGoal(goalOf(), {hoy.addDays(-1): CheckInStatus.done}),
    ]);
    await abrirMeta(tester, metas);
    await pulsarPausar(tester);
    expect(find.text('Vuelve el viernes 1 de enero'), findsOneWidget);
    await tocar(tester, find.text('Pausar').last);
    expect(
      metas.goals.single.goal.pauseAt(hoy),
      GoalPause(hoy, d('2026-12-31')),
    );
    expect(metas.goals.single.streak(hoy), 1);
    await tester.scrollUntilVisible(find.text('Reanudar hoy'), -300);
    expect(find.text('Descansa hasta el 31 de diciembre'), findsOneWidget);
    await tocar(tester, find.text('Reanudar hoy'));
    expect(metas.goals.single.goal.pauseAt(hoy), isNull);
    expect(find.text('Reanudar hoy'), findsNothing);
  });

  testWidgets('rf26.1 se pausa hasta una fecha o sin ella', (tester) async {
    final metas = FakeGoalsRepository([TrackedGoal(goalOf(), const {})]);
    await abrirMeta(tester, metas);
    await pulsarPausar(tester);
    await tocar(tester, find.text('Hasta una fecha'));
    await tester.tap(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text('28'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ACEPTAR').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Vuelve el martes 29 de diciembre'), findsOneWidget);
    await tocar(tester, find.text('Hasta que yo la reanude'));
    await tocar(tester, find.text('Pausar').last);
    expect(metas.goals.single.goal.pauseAt(hoy), GoalPause(hoy));
  });

  testWidgets('rf26.1 cerrar la hoja no pausa nada', (tester) async {
    final metas = FakeGoalsRepository([TrackedGoal(goalOf(), const {})]);
    await abrirMeta(tester, metas);
    await pulsarPausar(tester);
    await tocar(tester, find.text('Ahora no'));
    expect(metas.goals.single.goal.pauseAt(hoy), isNull);
  });

  testWidgets('rf26.2 se pausan todas y se reanudan todas', (tester) async {
    final yaEnPausa = GoalPause(hoy, d('2027-02-01'));
    final metas = FakeGoalsRepository([
      TrackedGoal(goalOf(id: 'a', text: 'Leer'), const {}),
      TrackedGoal(goalOf(id: 'b', text: 'Correr'), const {}),
      TrackedGoal(goalOf(id: 'c', text: 'Nadar').paused(yaEnPausa), const {}),
    ]);
    List<GoalPause?> pausas() => [
      for (final m in metas.goals) m.goal.pauseAt(hoy),
    ];
    await pumpApp(tester, metas);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Pausar todas'));
    await tocar(tester, find.text('Hasta que yo las reanude'));
    await tocar(tester, find.text('Pausar'));
    expect(pausas(), [GoalPause(hoy), GoalPause(hoy), yaEnPausa]);
    await tocar(tester, find.text('Reanudar todas'));
    expect(pausas(), [null, null, null]);
    expect(find.text('Pausar todas'), findsOneWidget);
  });

  testWidgets('rf26.2 sin metas no se ofrece', (tester) async {
    await pumpApp(tester, FakeGoalsRepository());
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Pausar todas'), findsNothing);
  });
}
