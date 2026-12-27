import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/presentation/today_page.dart';

import '../../support/fake_coach.dart';
import '../../support/fake_goals_repository.dart';
import '../../support/fake_preferences.dart';
import '../../support/fake_sync_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  late FakeCoach ia;
  late FakeGoalsRepository metas;
  late FakePreferences nuevo;
  late FakeSyncRepository servidor;

  setUp(() {
    ia = FakeCoach();
    metas = FakeGoalsRepository();
    nuevo = FakePreferences()..guide = false;
    servidor = FakeSyncRepository();
  });

  Future<void> abrir(WidgetTester tester) =>
      pumpApp(tester, metas, preferences: nuevo, sync: servidor, coach: ia);

  Future<void> tocar(WidgetTester tester, String texto) async {
    final boton = find.text(texto).first;
    await tester.ensureVisible(boton);
    await tester.pumpAndSettle();
    await tester.tap(boton);
    await tester.pumpAndSettle();
  }

  Future<void> responder(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'Aprender inglés');
    await tocar(tester, 'Siguiente');
    await tocar(tester, 'Siguiente');
    await tocar(tester, 'Noche');
    await tocar(tester, 'Ver ideas');
  }

  final pregunta = find.text('¿Qué quieres lograr?');

  testWidgets('rf02.1 la primera vez se abre sola, y nunca más', (
    tester,
  ) async {
    await abrir(tester);
    expect(pregunta, findsOneWidget);
    await tocar(tester, 'Saltar');
    expect(find.byType(TodayPage), findsOneWidget);
    expect(nuevo.guide, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await abrir(tester);
    expect(pregunta, findsNothing);
  });

  testWidgets('s58 un ejemplo responde la primera pregunta y Sol sube', (
    tester,
  ) async {
    await abrir(tester);
    int cielo() => tester.widget<SolScene>(find.byType(SolScene)).stage;
    final antes = cielo();
    await tocar(tester, 'Dormir mejor');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Dormir mejor',
    );
    await tocar(tester, 'Siguiente');
    expect(find.text('2 de 3'), findsOneWidget);
    expect(cielo(), greaterThan(antes));
  });

  for (var paso = 0; paso < 3; paso++) {
    testWidgets('rf02.4 se puede saltar en la pregunta ${paso + 1}', (
      tester,
    ) async {
      await abrir(tester);
      await tester.enterText(find.byType(TextField), 'Aprender inglés');
      for (var i = 0; i < paso; i++) {
        await tocar(tester, 'Siguiente');
      }
      expect(find.text('${paso + 1} de 3'), findsOneWidget);
      await tocar(tester, 'Saltar');
      expect(find.byType(TodayPage), findsOneWidget);
      expect(ia.wishes, isEmpty);
      expect(metas.goals, isEmpty);
    });
  }

  testWidgets('rf02.3 sin internet ofrece plantillas y se pueden agregar', (
    tester,
  ) async {
    ia.answer = const Err(CoachFailure.offline);
    await abrir(tester);
    await responder(tester);
    expect(
      find.text('Sin conexión. Inténtalo cuando vuelva internet.'),
      findsOneWidget,
    );
    expect(find.text('Agregar'), findsNWidgets(3));
    expect(find.text('Escribir mi meta'), findsOneWidget);

    await tocar(tester, 'Agregar');
    await tocar(tester, 'Listo');
    expect(find.byType(TodayPage), findsOneWidget);
    final meta = metas.goals.single.goal;
    expect(meta.details.dayPart, DayPart.night);
    expect(meta.details.cue, 'Después de cenar');
    expect(meta.details.minimalVersion, isNotNull);
    // S-43: el porqué era de su deseo, no de la plantilla.
    expect(meta.details.why, isNull);
  });

  testWidgets('rf02.3 las plantillas son válidas en cualquier momento', (
    tester,
  ) async {
    ia.answer = const Err(CoachFailure.unavailable);
    for (final momento in ['Mañana', 'Tarde', 'Noche', 'Siempre']) {
      metas = FakeGoalsRepository();
      nuevo.guide = false;
      await abrir(tester);
      await tester.enterText(find.byType(TextField), 'Estar mejor');
      await tocar(tester, 'Siguiente');
      await tocar(tester, 'Siguiente');
      await tocar(tester, momento);
      await tocar(tester, 'Ver ideas');
      for (var i = 0; i < 3; i++) {
        await tocar(tester, 'Agregar');
      }
      expect(metas.goals, hasLength(3), reason: momento);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('rf02.3 cuando vuelve la IA, reintentar trae sus propuestas', (
    tester,
  ) async {
    ia.answer = const Err(CoachFailure.unavailable);
    await abrir(tester);
    await responder(tester);
    ia.answer = const Ok(CoachProposals([idiomas]));
    await tocar(tester, 'Reintentar');
    expect(find.text(idiomas.text), findsOneWidget);
    expect(find.text('Agregar'), findsOneWidget);
  });

  testWidgets('s09 una cuenta que ya tiene metas no ve la guía', (
    tester,
  ) async {
    metas = FakeGoalsRepository([TrackedGoal(goalOf(), const {})]);
    await abrir(tester);
    expect(pregunta, findsNothing);
    expect(nuevo.guide, isTrue);
  });

  testWidgets('s45 tampoco si sus metas están en «Borradas»', (tester) async {
    metas = FakeGoalsRepository([
      TrackedGoal(goalOf().deleted(DateTime(2026, 12, 24)), const {}),
    ]);
    await abrir(tester);
    expect(pregunta, findsNothing);
  });

  testWidgets('s45 espera a saber si la cuenta tiene metas', (tester) async {
    servidor.firstDownload = true;
    await abrir(tester);
    expect(pregunta, findsNothing);
    expect(nuevo.guide, isFalse);
    servidor.firstDownload = false;
    await tester.pumpAndSettle();
    expect(pregunta, findsOneWidget);
  });

  testWidgets('s45 no interrumpe a quien ya está escribiendo', (tester) async {
    servidor.firstDownload = true;
    await abrir(tester);
    await tester.tap(find.byTooltip('Nueva meta'));
    await tester.pumpAndSettle();
    servidor.firstDownload = false;
    await tester.pumpAndSettle();
    expect(pregunta, findsNothing);
    expect(find.text('Nueva meta'), findsOneWidget);
  });
}
