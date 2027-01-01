import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/month/domain/month.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

/// RF-25.6: «Tu mes» por área.
void main() {
  final hoy = d('2026-12-25');
  final salud = Area.builtIn.first.id;
  final ayer = hoy.addDays(-1);
  final metas = [
    TrackedGoal(goalOf(id: 'a', text: 'Leer', createdOn: '2026-12-24'), {
      ayer: CheckInStatus.done,
    }),
    TrackedGoal(
      goalOf(id: 'b', text: 'Correr', areaId: salud, createdOn: '2026-12-23'),
      {d('2026-12-23'): CheckInStatus.done, ayer: CheckInStatus.none},
    ),
  ];

  test('rf25.6 filtrar no cambia los colores ni los días de sol', () {
    final todas = MonthSummary.of(metas, Month.of(hoy), today: hoy);
    final una = MonthSummary.of(
      metas,
      Month.of(hoy),
      today: hoy,
      where: (g) => g.details.areaId == null,
    );
    expect(una.goals, [todas.goals.first]);
    expect((una.done, una.total), (1, 1));
    // Ese día cumplió «Leer», pero no todas.
    expect(una.isSunny(24), isFalse);
    expect(una.sunnyDays, todas.sunnyDays);
    final otra = MonthSummary.of(
      metas,
      Month.of(hoy),
      today: hoy,
      where: (g) => g.details.areaId == salud,
    );
    expect(otra.goals.single.order, 1);
  });

  testWidgets('rf25.6 se filtra por área y se vuelve a todas', (tester) async {
    await pumpApp(tester, FakeGoalsRepository(metas));
    await tester.tap(find.text('Tu mes'));
    await tester.pumpAndSettle();
    expect(find.text('2 de 3'), findsOneWidget);
    // Solo las que usa alguna meta.
    expect(find.text('Casa'), findsNothing);
    await tester.tap(find.text('Salud'));
    await tester.pumpAndSettle();
    expect(find.text('1 de 2'), findsOneWidget);
    expect(find.text('50 % de tus metas de Salud'), findsOneWidget);
    await tester.tap(find.text('Todas'));
    await tester.pumpAndSettle();
    expect(find.text('2 de 3'), findsOneWidget);
  });

  testWidgets('rf25.6 sin áreas, «Tu mes» se ve como antes', (tester) async {
    await pumpApp(tester, FakeGoalsRepository([metas.first]));
    await tester.tap(find.text('Tu mes'));
    await tester.pumpAndSettle();
    expect(find.text('Todas'), findsNothing);
  });

  testWidgets('rf25.6 un mes sin metas de esa área no falla', (tester) async {
    await pumpApp(
      tester,
      FakeGoalsRepository([
        TrackedGoal(goalOf(id: 'a', createdOn: '2026-11-02'), const {}),
        metas.last,
      ]),
    );
    await tester.tap(find.text('Tu mes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salud'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mes anterior'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byTooltip('Meta siguiente'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byTooltip('Meta siguiente'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Meta siguiente'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
