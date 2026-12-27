import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/today/presentation/today_page.dart';

import '../../support/fake_coach.dart';
import '../../support/fake_goals_repository.dart';
import '../../support/pump_app.dart';

void main() {
  late FakeCoach ia;
  late FakeGoalsRepository metas;

  setUp(() {
    ia = FakeCoach();
    metas = FakeGoalsRepository();
  });

  Future<void> tocar(WidgetTester tester, String texto) async {
    final boton = find.text(texto).first;
    await tester.ensureVisible(boton);
    await tester.pumpAndSettle();
    await tester.tap(boton);
    await tester.pumpAndSettle();
  }

  Future<void> preguntas(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'Aprender inglés');
    await tocar(tester, 'Siguiente');
    await tester.enterText(find.byType(TextField), 'Quiero viajar');
    await tocar(tester, 'Siguiente');
    await tocar(tester, 'Noche');
    await tocar(tester, 'Ver ideas');
  }

  Future<void> abrir(WidgetTester tester) async {
    await pumpApp(tester, metas, coach: ia);
    await tocar(tester, 'Ayúdame a elegir');
  }

  testWidgets('rf02.1 pregunta qué, por qué y cuándo', (tester) async {
    await abrir(tester);
    expect(find.text('¿Qué quieres lograr?'), findsOneWidget);
    await tocar(tester, 'Siguiente');
    expect(find.text('Escribe lo que quieres lograr.'), findsOneWidget);
    await preguntas(tester);
    expect(
      ia.wishes.single,
      const Wish(
        text: 'Aprender inglés',
        why: 'Quiero viajar',
        availableAt: DayPart.night,
      ),
    );
  });

  testWidgets('rf09.3 agrega una, rechaza otra y vuelve a Hoy', (tester) async {
    await abrir(tester);
    await preguntas(tester);
    expect(find.text('Escuchar inglés 10 minutos'), findsOneWidget);
    expect(find.text('Lun, mié · Noche'), findsOneWidget);
    expect(find.text('Después de cenar'), findsOneWidget);
    expect(metas.goals, isEmpty);

    await tocar(tester, 'Agregar');
    expect(find.text('Agregada'), findsOneWidget);
    await tester.tap(find.byTooltip('Descartar'));
    await tester.pumpAndSettle();
    expect(find.text('Anotar 3 palabras nuevas'), findsNothing);
    await tocar(tester, 'Listo');
    expect(find.byType(TodayPage), findsOneWidget);
    expect(metas.goals.single.goal.details.why, 'Quiero viajar');
  });

  testWidgets('rf02.2 una propuesta se puede editar antes de agregarla', (
    tester,
  ) async {
    await abrir(tester);
    await preguntas(tester);
    await tocar(tester, 'Editar');
    await tester.enterText(find.byType(TextField).first, 'Escuchar un podcast');
    await tocar(tester, 'Guardar');
    expect(find.text('Agregada'), findsOneWidget);
    expect(metas.goals.single.goal.details.text, 'Escuchar un podcast');
  });

  testWidgets('rf02.2 salir de la edición sin guardar no la agrega', (
    tester,
  ) async {
    await abrir(tester);
    await preguntas(tester);
    await tocar(tester, 'Editar');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Agregada'), findsNothing);
    expect(metas.goals, isEmpty);
  });

  testWidgets('rf09.4 si falla ofrece reintentar o escribir a mano', (
    tester,
  ) async {
    ia.answer = const Err(CoachFailure.unavailable);
    await abrir(tester);
    await preguntas(tester);
    expect(
      find.text('No pude ayudarte ahora. Puedes escribir la meta tú mismo.'),
      findsOneWidget,
    );
    await tocar(tester, 'Reintentar');
    expect(ia.wishes, hasLength(2));
    await tocar(tester, 'Escribir mi meta');
    expect(find.text('Nueva meta'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TodayPage), findsOneWidget);
  });

  testWidgets('rf10.3 al llegar al límite no ofrece reintentar', (
    tester,
  ) async {
    ia.answer = const Err(CoachFailure.limit);
    await abrir(tester);
    await preguntas(tester);
    expect(find.text('Reintentar'), findsNothing);
    expect(find.text('Escribir mi meta'), findsOneWidget);
  });

  testWidgets('rf09.5 un deseo peligroso muestra apoyo y ninguna meta', (
    tester,
  ) async {
    ia.answer = const Ok(CoachSupport('Habla con alguien de confianza'));
    await abrir(tester);
    await preguntas(tester);
    expect(find.text('Habla con alguien de confianza'), findsOneWidget);
    expect(find.text('Agregar'), findsNothing);
    expect(find.text('Escribir mi meta'), findsNothing);
  });

  testWidgets('rf02 atrás vuelve a la pregunta anterior con lo escrito', (
    tester,
  ) async {
    await abrir(tester);
    await tester.enterText(find.byType(TextField), 'Aprender inglés');
    await tocar(tester, 'Siguiente');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Aprender inglés'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TodayPage), findsOneWidget);
  });

  group('rf10 mejorar', () {
    Future<void> escribir(WidgetTester tester) async {
      await pumpApp(tester, metas, coach: ia);
      await tester.tap(find.byTooltip('Nueva meta'));
      await tester.pumpAndSettle();
      expect(find.text('Mejorar con IA'), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'Inglés');
      await tester.pumpAndSettle();
      ia.answer = const Ok(CoachProposals([idiomas]));
    }

    testWidgets('rf10.1 muestra la original junto a la propuesta', (
      tester,
    ) async {
      await escribir(tester);
      ia.gate = Completer();
      await tester.tap(find.text('Mejorar con IA'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      ia.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Tu meta'), findsOneWidget);
      expect(find.text('Inglés'), findsNWidgets(2));
      expect(find.text(idiomas.text), findsOneWidget);

      await tocar(tester, 'Usar esta');
      expect(find.text(idiomas.text), findsOneWidget);
      expect(find.text(idiomas.cue), findsOneWidget);
      expect(metas.goals, isEmpty);
      await tocar(tester, 'Guardar');
      expect(metas.goals.single.goal.details.text, idiomas.text);
      expect(metas.goals.single.goal.schedules.single.days, everyDay);
    });

    testWidgets('rf10.2 se puede conservar la original', (tester) async {
      await escribir(tester);
      await tocar(tester, 'Mejorar con IA');
      await tocar(tester, 'Conservar la mía');
      await tocar(tester, 'Guardar');
      expect(metas.goals.single.goal.details.text, 'Inglés');
      expect(metas.goals.single.goal.details.cue, isNull);
    });

    testWidgets('rf09.4 si falla, lo escrito sigue ahí', (tester) async {
      await escribir(tester);
      ia.answer = const Err(CoachFailure.offline);
      await tocar(tester, 'Mejorar con IA');
      expect(
        find.text('Sin conexión. Inténtalo cuando vuelva internet.'),
        findsOneWidget,
      );
      await tocar(tester, 'Conservar la mía');
      expect(find.text('Inglés'), findsOneWidget);
    });
  });
}
