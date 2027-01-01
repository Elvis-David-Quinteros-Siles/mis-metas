import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

import '../../support/fake_areas.dart';
import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  final hoy = d('2026-12-25');
  final salud = Area.builtIn[0].id;
  final aprender = Area.builtIn[1].id;

  List<TrackedGoal> metas() => [
    for (final meta in [
      goalOf(id: '1', text: 'Leer', areaId: aprender, dayPart: DayPart.night),
      goalOf(
        id: '2',
        text: 'Estudiar inglés',
        areaId: aprender,
      ).paused(GoalPause(hoy, d('2027-01-10'))),
      goalOf(id: '3', text: 'Entrenar', areaId: salud, days: const {1, 3}),
      goalOf(id: '4', text: 'Ahorrar').paused(GoalPause(hoy)),
    ])
      TrackedGoal(meta, const {}),
  ];

  Future<void> abrir(
    WidgetTester tester, {
    List<TrackedGoal>? goals,
    FakeAreas? areas,
  }) async {
    await pumpApp(tester, FakeGoalsRepository(goals ?? metas()), areas: areas);
    await tester.tap(find.byTooltip('Mis metas'));
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, String texto) async {
    await tester.tap(find.text(texto).last);
    await tester.pumpAndSettle();
  }

  testWidgets('rf25.4 reúne las activas y las que están en pausa', (
    tester,
  ) async {
    await abrir(tester);
    expect(find.text('4 metas'), findsOneWidget);
    expect(find.text('Noche · Todos los días'), findsOneWidget);
    expect(find.text('En pausa hasta el 10 de enero'), findsOneWidget);
    expect(find.text('En pausa'), findsOneWidget);
  });

  testWidgets('rf25.4 busca, y se puede borrar la búsqueda', (tester) async {
    await abrir(tester);
    await tester.enterText(find.byType(TextField), 'INGLES');
    await tester.pumpAndSettle();
    expect(find.text('1 meta'), findsOneWidget);
    expect(find.text('Estudiar inglés'), findsOneWidget);
    await tester.tap(find.byTooltip('Borrar la búsqueda'));
    await tester.pumpAndSettle();
    expect(find.text('4 metas'), findsOneWidget);
  });

  testWidgets('rf25.5 combina filtros y los quita de una vez', (tester) async {
    await abrir(tester);
    await tocar(tester, 'Área');
    await tocar(tester, 'Aprender');
    expect(find.text('2 metas'), findsOneWidget);
    await tocar(tester, 'Estado');
    await tocar(tester, 'Activas');
    expect(find.text('1 meta'), findsOneWidget);
    expect(find.text('Leer'), findsOneWidget);
    await tocar(tester, 'Momento');
    await tocar(tester, 'Mañana');
    expect(
      find.textContaining('No hay metas con esa búsqueda'),
      findsOneWidget,
    );
    await tocar(tester, 'Quitar filtros');
    expect(find.text('4 metas'), findsOneWidget);
    expect(find.text('Quitar filtros'), findsNothing);
  });

  testWidgets('rf25.5 si se quita el área elegida, se ven todas', (
    tester,
  ) async {
    const musica = Area(id: 'musica', name: 'Música', style: 6);
    final areas = FakeAreas([musica]);
    await abrir(tester, areas: areas);
    await tocar(tester, 'Área');
    await tocar(tester, 'Música');
    expect(find.text('0 metas'), findsOneWidget);
    await areas.remove(musica);
    await tester.pumpAndSettle();
    expect(find.text('4 metas'), findsOneWidget);
  });

  testWidgets('rf25.3 el lector de pantalla dice el área', (tester) async {
    final lector = tester.ensureSemantics();
    await abrir(tester);
    expect(
      find.bySemanticsLabel(RegExp('Salud.*Entrenar', dotAll: true)),
      findsOneWidget,
    );
    await tocar(tester, 'Área');
    await tocar(tester, 'Salud');
    expect(
      tester.getSemantics(find.text('Salud')),
      isSemantics(isButton: true, isSelected: true),
    );
    lector.dispose();
  });

  testWidgets('rf25.4 tocar una meta abre su detalle', (tester) async {
    await abrir(tester);
    await tocar(tester, 'Entrenar');
    expect(find.byTooltip('Editar'), findsOneWidget);
  });

  testWidgets('rf25.4 sin metas invita a empezar', (tester) async {
    await abrir(tester, goals: const []);
    expect(find.textContaining('Aquí verás todas tus metas'), findsOneWidget);
  });
}
