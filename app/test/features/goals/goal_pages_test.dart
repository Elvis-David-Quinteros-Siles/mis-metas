import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_photo.dart';
import 'package:mismetas/features/today/presentation/today_page.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_photos.dart';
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
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Más detalles'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Más detalles'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Noche'));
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

    expect(find.byType(TodayPage), findsOneWidget);
    expect(find.text('Leer'), findsOneWidget);
    expect(find.text('La cena'), findsOneWidget);
    expect(repositorio.goals.single.goal.details.dayPart, DayPart.night);
  });

  testWidgets('s56 el cielo y Sol muestran el momento elegido', (tester) async {
    await pumpApp(tester, FakeGoalsRepository());
    await tester.tap(find.byTooltip('Nueva meta'));
    await tester.pumpAndSettle();
    SolScene escena() => tester.widget<SolScene>(find.byType(SolScene));
    final siempre = escena().stage;
    // Se ve sin abrir «Más detalles».
    await tester.ensureVisible(find.text('Noche'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Noche'));
    await tester.pumpAndSettle();
    expect(escena().stage, isNot(siempre));
    expect(escena().mood, SolMood.moon);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Noche')),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
  });

  testWidgets('rf03.2 pide al menos un día', (tester) async {
    tester.view
      ..physicalSize = const Size(720, 1440)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await pumpApp(tester, FakeGoalsRepository());
    await tester.tap(find.byTooltip('Nueva meta'));
    await tester.pumpAndSettle();
    // S-38: ninguno queda solo en otra fila en una pantalla de 360.
    expect({
      for (var i = 0; i < 7; i++)
        tester.getTopLeft(find.byType(FilterChip).at(i)).dy,
    }, hasLength(1));
    await tester.enterText(find.byType(TextField).first, 'Leer');
    for (final chip in tester.widgetList<FilterChip>(find.byType(FilterChip))) {
      chip.onSelected!(false);
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Elige al menos un día.'), findsOneWidget);
  });

  testWidgets('rf07.1 se elige una foto, se ve en la meta y se quita', (
    tester,
  ) async {
    final accesible = tester.ensureSemantics();
    final repositorio = FakeGoalsRepository([
      TrackedGoal(goalOf(why: 'Me relaja'), const {}),
    ]);
    await pumpApp(tester, repositorio, photos: FakePhotos());

    Future<void> tocar(Finder boton) async {
      await tester.ensureVisible(boton);
      await tester.pumpAndSettle();
      await tester.tap(boton);
      await tester.pumpAndSettle();
    }

    await tocar(find.byTooltip('Ver «Leer»'));
    expect(find.byType(GoalPhoto), findsNothing);
    await tocar(find.byTooltip('Editar'));
    expect(find.text('Quitar foto'), findsNothing);
    await tocar(find.text('Elegir foto'));
    expect(find.byType(GoalPhoto), findsOneWidget);
    // RNF-03: los tres botones se pueden tocar con comodidad.
    for (final boton in ['Elegir foto', 'Tomar foto', 'Quitar foto']) {
      final zona = find.ancestor(
        of: find.text(boton),
        matching: find.bySubtype<TextButton>(),
      );
      expect(tester.getSize(zona).height, greaterThanOrEqualTo(48));
    }
    await tocar(find.text('Guardar'));
    // Va debajo del calendario.
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Foto de «Leer»'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.bySemanticsLabel('Foto de «Leer»'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byTooltip('Editar'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );

    await tocar(find.byTooltip('Editar'));
    await tocar(find.text('Quitar foto'));
    await tocar(find.text('Guardar'));
    expect(find.byType(GoalPhoto), findsNothing);
    accesible.dispose();
  });

  testWidgets('rf07.4 explica cuando la foto todavía no se puede ver', (
    tester,
  ) async {
    final meta = goalOf();
    await pumpApp(
      tester,
      FakeGoalsRepository([
        TrackedGoal(meta.withDetails(meta.details.withPhoto('x')), const {}),
      ]),
      photos: FakePhotos()..online = false,
    );
    await tester.tap(find.byTooltip('Ver «Leer»'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('La foto se verá cuando vuelva internet.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('La foto se verá cuando vuelva internet.'),
      findsOneWidget,
    );
  });

  testWidgets('rf08.1 borra, deshace durante 8 segundos y luego ya no', (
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
      await tester.scrollUntilVisible(find.text('«Me relaja»'), 100);
      expect(find.text('«Me relaja»'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Borrar esta meta'), 100);
      await tester.ensureVisible(find.text('Borrar esta meta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Borrar esta meta'));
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
    await scrollTo(tester, find.text('Borradas'));
    await tester.tap(find.text('Borradas'));
    await tester.pumpAndSettle();
    expect(find.text('Vencida'), findsNothing);
    expect(find.text('Quedan 20 días'), findsOneWidget);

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
    expect(find.text('Racha'), findsOneWidget);
    expect(find.text('Cumplida 2 días'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('1 página'), 100);
    expect(find.text('1 página'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Tus días'), 100);
    expect(find.text('Todos los días · Cualquier momento'), findsOneWidget);

    await tester.scrollUntilVisible(find.byTooltip('Editar'), -200);
    await tester.ensureVisible(find.byTooltip('Editar'));
    await tester.pumpAndSettle();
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
