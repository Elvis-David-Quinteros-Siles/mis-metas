import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  testWidgets('rf03 crea la primera meta con sus detalles', (tester) async {
    final repositorio = FakeGoalsRepository();
    await pumpApp(tester, repositorio);
    await tester.tap(find.text('Escribir mi primera meta'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe tu meta.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Leer');
    await tester.tap(find.text('Más detalles'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Noche'));
    await tester.enterText(
      find.widgetWithText(TextField, '¿Después de qué?'),
      'La cena',
    );
    await tester.ensureVisible(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Leer'), findsOneWidget);
    expect(find.text('La cena'), findsOneWidget);
    expect(repositorio.goals.single.goal.details.dayPart, DayPart.night);
  });

  testWidgets('rf03.2 pide al menos un día', (tester) async {
    await pumpApp(tester, FakeGoalsRepository());
    await tester.tap(find.byTooltip('Nueva meta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Leer');
    for (final chip in tester.widgetList<FilterChip>(find.byType(FilterChip))) {
      chip.onSelected!(false);
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Elige al menos un día.'), findsOneWidget);
  });

  testWidgets('rf08 borra, deshace durante 8 segundos y luego ya no', (
    tester,
  ) async {
    final repositorio = FakeGoalsRepository([
      TrackedGoal(goalOf(why: 'Me relaja'), {
        d('2026-12-24'): CheckInStatus.done,
      }),
    ]);
    await pumpApp(tester, repositorio);

    Future<void> borrar() async {
      await tester.tap(find.byTooltip('Ver «Leer»'));
      await tester.pumpAndSettle();
      expect(find.text('Me relaja'), findsOneWidget);
      await tester.tap(find.byTooltip('Borrar'));
      await tester.pumpAndSettle();
      expect(find.text('Meta borrada'), findsOneWidget);
      expect(repositorio.goals.single.goal.deletedAt, isNotNull);
    }

    await borrar();
    await tester.pump(const Duration(seconds: 6));
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(repositorio.goals.single.goal.deletedAt, isNull);
    expect(find.text('Leer'), findsOneWidget);

    await borrar();
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    expect(find.text('Deshacer'), findsNothing);
  });

  testWidgets('rf08.2 se recupera desde «Borradas»', (tester) async {
    final repositorio = FakeGoalsRepository([
      TrackedGoal(goalOf().deleted(DateTime(2026, 12, 15, 9)), const {}),
      TrackedGoal(
        goalOf(id: 'vieja', text: 'Vencida').deleted(DateTime(2026, 11, 1)),
        const {},
      ),
    ]);
    await pumpApp(tester, repositorio);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Borradas'));
    await tester.pumpAndSettle();
    expect(find.text('Vencida'), findsNothing);
    expect(find.text('Quedan 20 días para recuperarla'), findsOneWidget);

    await tester.tap(find.text('Recuperar'));
    await tester.pumpAndSettle();
    expect(find.text('No hay metas borradas.'), findsOneWidget);
    expect(repositorio.goals.first.goal.deletedAt, isNull);
  });

  testWidgets('rf03 el detalle muestra la racha y permite editar', (
    tester,
  ) async {
    await pumpApp(
      tester,
      FakeGoalsRepository([
        TrackedGoal(goalOf(minimalVersion: '1 página'), {
          d('2026-12-24'): CheckInStatus.done,
          d('2026-12-23'): CheckInStatus.minimal,
        }),
      ]),
    );
    await tester.tap(find.byTooltip('Ver «Leer»'));
    await tester.pumpAndSettle();
    expect(find.text('2 días seguidos'), findsOneWidget);
    expect(find.text('1 página'), findsOneWidget);
    expect(find.text('Últimos 30 días'), findsOneWidget);

    await tester.tap(find.byTooltip('Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Leer más');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Leer más'), findsOneWidget);
  });

  testWidgets('rf03 sin historial lo dice con amabilidad', (tester) async {
    await pumpApp(
      tester,
      FakeGoalsRepository([
        TrackedGoal(goalOf(createdOn: '2026-12-25'), const {}),
      ]),
    );
    await tester.tap(find.byTooltip('Ver «Leer»'));
    await tester.pumpAndSettle();
    expect(find.text('Aquí aparecerán tus avances.'), findsOneWidget);
  });
}
