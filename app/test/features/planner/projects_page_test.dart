import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/planner/domain/planner.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_planner.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  final hoy = d('2026-12-25');

  List<PlannerItem> tesis({
    int hechos = 1,
    String? fin,
    String? terminada,
    String? area,
  }) => [
    Project(
      id: 'tesis',
      name: 'Escribir mi tesis',
      areaId: area,
      dueOn: fin == null ? null : d(fin),
      finishedOn: terminada == null ? null : d(terminada),
    ),
    for (final (i, texto) in [
      'Elegir el tema',
      'Reunir las notas',
      'Escribir el primer capítulo',
    ].indexed)
      ProjectStep(
        id: 'paso-$i',
        projectId: 'tesis',
        text: texto,
        position: (i + 1) * 1024,
        doneOn: i < hechos ? d('2026-12-20') : null,
      ),
  ];

  Future<void> tocar(WidgetTester tester, Finder que) async {
    await tester.ensureVisible(que);
    await tester.pumpAndSettle();
    await tester.tap(que);
    await tester.pumpAndSettle();
  }

  Future<void> abrir(WidgetTester tester, FakePlanner planes) async {
    tester.view
      ..physicalSize = const Size(800, 1600)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await pumpApp(tester, FakeGoalsRepository(), planner: planes);
    await tester.tap(find.byTooltip('Mis metas'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Planes'));
  }

  TrackedProject meta(FakePlanner planes) => planes.planner.projects.single;
  List<String> pasos(FakePlanner planes) => [
    for (final s in meta(planes).steps) s.text,
  ];

  testWidgets('rf30.1 se crea desde Planes, con sus pasos', (tester) async {
    final planes = FakePlanner();
    await abrir(tester, planes);
    await tocar(tester, find.text('Nueva meta grande'));
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Escribe qué quieres lograr.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Mudarme');
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Escribe al menos un paso.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), 'Buscar piso');
    // «Siguiente» en el teclado abre otro paso.
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(2), 'Embalar');
    await tocar(tester, find.text('Área'));
    await tocar(tester, find.text('Casa'));
    await tocar(tester, find.text('Por qué'));
    await tester.enterText(find.byType(TextField).last, 'Más luz');
    await tocar(tester, find.text('Guardar'));
    expect(pasos(planes), ['Buscar piso', 'Embalar']);
    expect(meta(planes).project.why, 'Más luz');
    expect(meta(planes).project.areaId, Area.builtIn[4].id);
    // Se abre su camino, y volver lleva a Planes.
    expect(find.text('0 de 2 pasos'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('0 de 2'), findsOneWidget);
    expect(find.text('Buscar piso'), findsOneWidget);
  });

  testWidgets('rf30.2 Planes muestra cuánto va y cuál sigue', (tester) async {
    final planes = FakePlanner(tesis());
    await abrir(tester, planes);
    expect(find.text('1 de 3'), findsOneWidget);
    expect(find.text('Reunir las notas'), findsOneWidget);
    await tocar(tester, find.byTooltip('Marcar «Reunir las notas»'));
    expect(find.text('2 de 3'), findsOneWidget);
    expect(find.text('Escribir el primer capítulo'), findsOneWidget);
    expect(meta(planes).steps[1].doneOn, hoy);
    await tocar(tester, find.text('Deshacer'));
    expect(find.text('1 de 3'), findsOneWidget);
    expect(meta(planes).done, 1);
  });

  testWidgets('rf30.2 en su camino se marca y se desmarca', (tester) async {
    final planes = FakePlanner(tesis());
    await abrir(tester, planes);
    await tocar(tester, find.text('Escribir mi tesis'));
    expect(find.text('1 de 3 pasos'), findsOneWidget);
    expect(find.text('1 paso hecho'), findsOneWidget);
    expect(find.text('Elegir el tema'), findsNothing);
    await tocar(tester, find.text('Ya lo hice'));
    expect(find.text('2 pasos hechos'), findsOneWidget);
    await tocar(tester, find.text('Ver'));
    expect(find.text('Elegir el tema'), findsOneWidget);
    await tocar(tester, find.text('Desmarcar el último'));
    expect(meta(planes).done, 1);
    expect(meta(planes).next!.text, 'Reunir las notas');
  });

  testWidgets('rf30.3 un paso se cambia y se le pone día', (tester) async {
    final planes = FakePlanner(tesis());
    await abrir(tester, planes);
    await tocar(tester, find.text('Escribir mi tesis'));
    await tocar(tester, find.text('Escribir el primer capítulo'));
    await tester.enterText(find.byType(TextField), 'Escribir la introducción');
    await tocar(tester, find.text('Mañana'));
    await tocar(tester, find.text('Guardar'));
    final paso = meta(planes).steps.last;
    expect(paso.text, 'Escribir la introducción');
    expect(paso.plannedOn, hoy.addDays(1));
    expect(find.text('26 de diciembre'), findsOneWidget);
    // El día elegido se ve al volver a abrirlo, y se puede quitar.
    await tocar(tester, find.text('Escribir la introducción'));
    await tocar(tester, find.text('Algún día'));
    await tocar(tester, find.text('Guardar'));
    expect(meta(planes).steps.last.plannedOn, isNull);
  });

  testWidgets('rf30.2 se agregan y se quitan pasos', (tester) async {
    final planes = FakePlanner(tesis(hechos: 0));
    await abrir(tester, planes);
    await tocar(tester, find.text('Escribir mi tesis'));
    await tocar(tester, find.text('Agregar un paso'));
    await tocar(tester, find.text('Guardar'));
    expect(find.text('Escribe qué hay que hacer.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Entregarla');
    await tocar(tester, find.text('Guardar'));
    expect(pasos(planes).last, 'Entregarla');
    await tocar(tester, find.text('Entregarla'));
    await tocar(tester, find.text('Quitar el paso'));
    expect(find.text('¿Quitar «Entregarla»?'), findsOneWidget);
    await tocar(tester, find.text('Quitar el paso').last);
    expect(pasos(planes), hasLength(3));
  });

  testWidgets('s133 el único paso no se puede quitar', (tester) async {
    await abrir(tester, FakePlanner(tesis(hechos: 0).take(2)));
    await tocar(tester, find.text('Escribir mi tesis'));
    await tocar(tester, find.text('Elegir el tema'));
    expect(find.text('Quitar el paso'), findsNothing);
  });

  testWidgets('rf30.4 si pasó la fecha final, ofrece otra sin regañar', (
    tester,
  ) async {
    final planes = FakePlanner(tesis(fin: '2026-12-20'));
    await abrir(tester, planes);
    await tocar(tester, find.text('Escribir mi tesis'));
    expect(find.textContaining('20 de diciembre'), findsOneWidget);
    for (final palabra in ['venci', 'atras', 'tarde']) {
      expect(find.textContaining(palabra), findsNothing);
    }
    await tocar(tester, find.text('Elegir otra'));
    await tocar(tester, find.text('31'));
    await tocar(tester, find.text('ACEPTAR'));
    expect(meta(planes).project.dueOn, d('2026-12-31'));
    expect(find.text('Elegir otra'), findsNothing);
  });

  testWidgets('rf30.4 se puede seguir sin fecha', (tester) async {
    final planes = FakePlanner(tesis(fin: '2026-12-20'));
    await abrir(tester, planes);
    await tocar(tester, find.text('Escribir mi tesis'));
    await tocar(tester, find.text('Seguir sin fecha'));
    expect(meta(planes).project.dueOn, isNull);
  });

  testWidgets('rf30.5 con el último paso pregunta, y al aceptar celebra', (
    tester,
  ) async {
    final planes = FakePlanner(tesis(hechos: 2));
    await abrir(tester, planes);
    await tocar(tester, find.text('Escribir mi tesis'));
    await tocar(tester, find.text('Ya lo hice'));
    // La persona decide: marcar el último no la termina.
    expect(meta(planes).project.isFinished, isFalse);
    await tocar(tester, find.text('Sí, ¡la logré!'));
    expect(meta(planes).project.finishedOn, hoy);
    expect(find.text('¡Lo lograste!'), findsOneWidget);
    expect(tester.widget<SolScene>(find.byType(SolScene)).mood, SolMood.party);
    await tocar(tester, find.text('Seguir'));
    expect(find.text('Escribir mi tesis'), findsNothing);
    await tocar(tester, find.text('Terminadas (1)'));
    expect(find.text('Escribir mi tesis'), findsOneWidget);
    expect(find.text('Lograda el 25 de diciembre'), findsOneWidget);
  });

  testWidgets('s133 un paso nuevo pone en marcha una terminada', (
    tester,
  ) async {
    final planes = FakePlanner(tesis(hechos: 3, terminada: '2026-12-20'));
    await abrir(tester, planes);
    await tocar(tester, find.text('Terminadas (1)'));
    await tocar(tester, find.text('Escribir mi tesis'));
    expect(find.text('Sí, ¡la logré!'), findsNothing);
    await tocar(tester, find.text('Agregar un paso'));
    await tester.enterText(find.byType(TextField), 'Publicarla');
    await tocar(tester, find.text('Guardar'));
    expect(meta(planes).project.isFinished, isFalse);
    expect(find.text('3 de 4 pasos'), findsOneWidget);
  });

  testWidgets('rf30.2 con el lápiz se cambia el nombre y se quitan pasos', (
    tester,
  ) async {
    final planes = FakePlanner(tesis(area: Area.builtIn[1].id));
    await abrir(tester, planes);
    await tocar(tester, find.text('Escribir mi tesis'));
    await tocar(tester, find.byTooltip('Editar'));
    await tester.enterText(find.byType(TextField).first, 'Mi tesis');
    await tocar(tester, find.byTooltip('Quitar «Reunir las notas»'));
    expect(pasos(planes), hasLength(3));
    await tocar(tester, find.text('Guardar'));
    expect(meta(planes).project.name, 'Mi tesis');
    expect(meta(planes).project.areaId, Area.builtIn[1].id);
    expect(pasos(planes), ['Elegir el tema', 'Escribir el primer capítulo']);
    expect(find.text('1 de 2 pasos'), findsOneWidget);
  });

  testWidgets('rf30.2 los pasos se ordenan arrastrando su número', (
    tester,
  ) async {
    final planes = FakePlanner(tesis(hechos: 0));
    await abrir(tester, planes);
    await tocar(tester, find.text('Escribir mi tesis'));
    await tocar(tester, find.byTooltip('Editar'));
    final arrastre = await tester.startGesture(
      tester.getCenter(find.text('3')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    for (var i = 0; i < 10; i++) {
      await arrastre.moveBy(const Offset(0, -16));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await arrastre.up();
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Guardar'));
    expect(pasos(planes).first, 'Escribir el primer capítulo');
    expect(pasos(planes), hasLength(3));
  });

  testWidgets('s133 eliminarla pregunta antes', (tester) async {
    final planes = FakePlanner(tesis());
    await abrir(tester, planes);
    await tocar(tester, find.text('Escribir mi tesis'));
    await tocar(tester, find.byTooltip('Editar'));
    await tocar(tester, find.text('Eliminar la meta grande'));
    expect(planes.planner.projects, hasLength(1));
    await tocar(tester, find.text('Eliminar la meta grande').last);
    expect(planes.planner.projects, isEmpty);
    expect(find.text('Planes'), findsOneWidget);
    expect(find.text('Escribir mi tesis'), findsNothing);
  });

  testWidgets('si no se pudo guardar, se dice', (tester) async {
    final planes = FakePlanner(tesis())..fails = true;
    await abrir(tester, planes);
    await tocar(tester, find.text('Escribir mi tesis'));
    await tocar(tester, find.text('Ya lo hice'));
    expect(
      find.text('No pudimos guardarlo. Inténtalo otra vez.'),
      findsOneWidget,
    );
    expect(meta(planes).done, 1);
  });
}
