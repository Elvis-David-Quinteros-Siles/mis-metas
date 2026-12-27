import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  Future<void> abrir(WidgetTester tester, TrackedGoal meta) async {
    tester.view
      ..physicalSize = const Size(390, 1300)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester, FakeGoalsRepository([meta]));
    await tester.tap(find.byTooltip('Ver «Leer»'));
    await tester.pumpAndSettle();
  }

  /// Desde el 30 de noviembre: 18 cumplidos de 22 en diciembre.
  TrackedGoal ejemplo() => TrackedGoal(
    goalOf(createdOn: '2026-11-30'),
    {
      d('2026-11-30'): CheckInStatus.done,
      for (var dia = 1; dia <= 24; dia++)
        if (!const {4, 7, 11, 14, 19, 20}.contains(dia))
          d('2026-12-01').addDays(dia - 1): dia == 22
              ? CheckInStatus.minimal
              : CheckInStatus.done,
    },
    skipped: {d('2026-12-11')},
    restDays: {d('2026-12-19')},
  );

  testWidgets('rf17.1 rf17.3 rachas, total y porcentaje con su cantidad', (
    tester,
  ) async {
    await abrir(tester, ejemplo());
    expect(find.text('Cumplida 19 días'), findsOneWidget);
    expect(find.text('Racha'), findsOneWidget);
    // El número también está en el calendario.
    expect(find.text('4'), findsNWidgets(2));
    expect(find.text('Mejor racha'), findsOneWidget);
    expect(find.text('5'), findsNWidgets(2));
    expect(find.text('18 de 22'), findsOneWidget);
    expect(find.text('81 % del mes'), findsOneWidget);
  });

  testWidgets('rf17.4 el historial llega hasta la creación', (tester) async {
    await abrir(tester, ejemplo());
    IconButton boton(String nombre) => tester.widget(
      find.ancestor(
        of: find.byTooltip(nombre),
        matching: find.byType(IconButton),
      ),
    );
    expect(find.text('Diciembre 2026'), findsOneWidget);
    expect(boton('Mes siguiente').onPressed, isNull);
    await tester.tap(find.byTooltip('Mes anterior'));
    await tester.pumpAndSettle();
    expect(find.text('Noviembre 2026'), findsOneWidget);
    expect(find.text('1 de 1'), findsOneWidget);
    expect(boton('Mes anterior').onPressed, isNull);
  });

  testWidgets('rnf03 cada día se lee con lo que pasó', (tester) async {
    final handle = tester.ensureSemantics();
    await abrir(tester, ejemplo());
    for (final dia in [
      '3 de diciembre: Hecha',
      '4 de diciembre: Sin marcar',
      '11 de diciembre: Descanso',
      '19 de diciembre: Descanso',
      '22 de diciembre: Versión mínima',
    ]) {
      expect(find.bySemanticsLabel(dia), findsOneWidget, reason: dia);
    }
    handle.dispose();
  });

  testWidgets('s89 lo que está en cero no se muestra', (tester) async {
    await abrir(tester, TrackedGoal(goalOf(createdOn: '2026-12-20'), const {}));
    expect(find.text('Racha'), findsNothing);
    expect(find.text('Mejor racha'), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    expect(find.text('Aquí aparecerán tus avances.'), findsOneWidget);
  });
}
