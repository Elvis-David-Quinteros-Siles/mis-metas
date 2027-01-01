import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/areas_repository.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

import '../../support/fake_areas.dart';
import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  Future<void> tocar(WidgetTester tester, Finder que) async {
    await tester.ensureVisible(que);
    await tester.pumpAndSettle();
    await tester.tap(que);
    await tester.pumpAndSettle();
  }

  Future<void> abrir(
    WidgetTester tester,
    FakeAreas areas, [
    FakeGoalsRepository? metas,
  ]) async {
    await pumpApp(tester, metas ?? FakeGoalsRepository(), areas: areas);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Áreas'));
  }

  testWidgets('rf25.2 se crea un área, con límites en el nombre', (
    tester,
  ) async {
    final areas = FakeAreas();
    await abrir(tester, areas);
    expect(find.text('6 de 12 áreas'), findsOneWidget);
    await tester.tap(find.byTooltip('Agregar un área'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Escribe un nombre.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Música');
    await tocar(tester, find.text('Guardar'));
    // El primer estilo que no usa otra.
    expect(areas.areas.last.name, 'Música');
    expect(areas.areas.last.style, 6);
    expect(find.text('7 de 12 áreas'), findsOneWidget);
  });

  testWidgets('rf25.2 un área de la app se puede cambiar', (tester) async {
    final lector = tester.ensureSemantics();
    final areas = FakeAreas();
    await abrir(tester, areas);
    await tocar(tester, find.text('Salud'));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Salud',
    );
    await tester.enterText(find.byType(TextField), 'Mi cuerpo');
    await tocar(tester, find.bySemanticsLabel('Estilo 9'));
    await tocar(tester, find.text('Guardar'));
    expect(areas.areas.first.name, 'Mi cuerpo');
    expect(areas.areas.first.style, 8);
    lector.dispose();
  });

  testWidgets('rf25.2 quitar un área pregunta y conserva sus metas', (
    tester,
  ) async {
    final areas = FakeAreas();
    final metas = FakeGoalsRepository([
      TrackedGoal(goalOf(areaId: Area.builtIn.first.id), const {}),
    ]);
    await abrir(tester, areas, metas);
    expect(find.text('1 meta'), findsOneWidget);
    await tocar(tester, find.text('Salud'));
    await tocar(tester, find.text('Quitar el área'));
    expect(find.text('¿Quitar «Salud»?'), findsOneWidget);
    expect(areas.areas, hasLength(6));
    await tocar(tester, find.text('Quitar el área').last);
    expect(areas.areas, hasLength(5));
    expect(find.text('Salud'), findsNothing);
    expect(metas.goals, hasLength(1));
  });

  testWidgets('rf25.2 con 12 áreas no se ofrece otra', (tester) async {
    await abrir(
      tester,
      FakeAreas([
        for (var i = 0; i < 6; i++) Area(id: '$i', name: 'Mía $i', style: i),
      ]),
    );
    expect(find.byTooltip('Agregar un área'), findsNothing);
    await tester.scrollUntilVisible(
      find.textContaining('Ya tienes 12 áreas'),
      200,
    );
  });

  testWidgets('rf25.2 si no se pudo guardar, se dice', (tester) async {
    final areas = FakeAreas()..nextFailure = AreaFailure.storage;
    await abrir(tester, areas);
    await tocar(tester, find.text('Casa'));
    await tocar(tester, find.text('Guardar'));
    expect(
      find.text('No pudimos guardarlo. Inténtalo otra vez.'),
      findsOneWidget,
    );
  });

  testWidgets('rf25.1 al crear una meta se elige un área, o una nueva', (
    tester,
  ) async {
    final metas = FakeGoalsRepository();
    await pumpApp(tester, metas);
    await tester.tap(find.byTooltip('Nueva meta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Tocar');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Casa'));
    // Otra vez la quita.
    await tocar(tester, find.text('Casa'));
    await tocar(tester, find.text('Nueva'));
    await tester.enterText(find.byType(TextField).last, 'Música');
    await tocar(tester, find.text('Guardar').last);
    await tocar(tester, find.text('Guardar'));
    final creada = metas.goals.single.goal;
    expect(creada.details.text, 'Tocar');
    expect(creada.details.areaId, startsWith('area-'));
  });
}
