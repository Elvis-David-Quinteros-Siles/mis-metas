import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/presentation/today_page.dart';

import '../../support/fake_coach.dart';
import '../../support/fake_companion.dart';
import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  late FakeCompanion ia;
  late FakeCompanionStore telefono;
  late FakeGoalsRepository metas;
  late DateTime ahora;

  final hoy = d('2026-12-25');

  setUp(() {
    ia = FakeCompanion();
    telefono = FakeCompanionStore();
    ahora = viernes;
    metas = FakeGoalsRepository([
      TrackedGoal(
        goalOf(
          minimalVersion: '1 página',
          createdOn: '2026-12-25',
          measure: const Minutes(20),
        ),
        const {},
      ),
      TrackedGoal(
        goalOf(id: 'mesa', text: 'Ordenar la mesa', createdOn: '2026-12-25'),
        const {},
      ),
    ]);
  });

  Future<void> abrir(WidgetTester tester) => pumpApp(
    tester,
    metas,
    companion: ia,
    companionStore: telefono,
    now: () => ahora,
  );

  Future<void> tocar(WidgetTester tester, String texto) async {
    final boton = find.text(texto).last;
    await tester.ensureVisible(boton);
    await tester.pumpAndSettle();
    await tester.tap(boton);
    await tester.pumpAndSettle();
  }

  Future<void> conversar(WidgetTester tester) async {
    await abrir(tester);
    await tester.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
    await tester.pumpAndSettle();
  }

  Future<void> escribir(WidgetTester tester, String texto) async {
    await tester.enterText(find.byType(TextField), texto);
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();
  }

  group('aceptación', () {
    testWidgets('rf23.1 explica qué se envía antes del primer uso', (
      tester,
    ) async {
      telefono.isAccepted = false;
      await conversar(tester);
      expect(find.text('Antes de conversar'), findsOneWidget);
      expect(find.textContaining('Aquí no enviamos tu correo'), findsOneWidget);
      await tocar(tester, 'Ahora no');
      expect(find.byType(TodayPage), findsOneWidget);
      expect(telefono.isAccepted, isFalse);

      await tester.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
      await tester.pumpAndSettle();
      await tocar(tester, 'Aceptar y conversar');
      expect(telefono.isAccepted, isTrue);
      expect(find.text('Hola. ¿En qué te ayudo?'), findsOneWidget);
    });

    testWidgets('rf23.1 también antes de ordenar el día', (tester) async {
      telefono.isAccepted = false;
      await abrir(tester);
      await tocar(tester, 'Ordenar mi día');
      expect(find.text('Antes de conversar'), findsOneWidget);
      expect(ia.minutes, isEmpty);
    });
  });

  group('conversar', () {
    testWidgets('rf23.7 muestra cuántas consultas quedan', (tester) async {
      await conversar(tester);
      expect(find.text('Hoy te quedan 20 consultas'), findsOneWidget);
      await escribir(tester, 'Hola');
      expect(find.text('Hola'), findsOneWidget);
      expect(find.text('Te leo.'), findsOneWidget);
      expect(find.text('Hoy te quedan 19 consultas'), findsOneWidget);
    });

    testWidgets('rf23.3 acepta una propuesta y rechaza otra', (tester) async {
      ia.reply = const ChatMessage(
        ChatAuthor.coach,
        'Dos ideas:',
        proposals: [ChatProposal(idiomas), ChatProposal(vocabulario)],
      );
      await conversar(tester);
      await tocar(tester, 'Una idea de meta');
      expect(metas.goals, hasLength(2));
      await tocar(tester, 'Ahora no');
      expect(find.text('La dejamos pasar'), findsOneWidget);
      await tocar(tester, 'Aceptar');
      expect(find.text('Agregada'), findsOneWidget);
      expect(metas.goals.map((g) => g.goal.details.text), [
        'Leer',
        'Ordenar la mesa',
        idiomas.text,
      ]);
    });

    testWidgets('rf23.3 dice qué meta cambiaría', (tester) async {
      ia.reply = const ChatMessage(
        ChatAuthor.coach,
        'Algo más corto:',
        proposals: [ChatProposal(vocabulario, goalId: 'meta-1')],
      );
      await conversar(tester);
      await escribir(tester, 'Me cuesta leer');
      expect(find.text('Cambio en «Leer»'), findsOneWidget);
      await tocar(tester, 'Aceptar');
      expect(find.text('Meta cambiada'), findsOneWidget);
      expect(metas.goals, hasLength(2));
      expect(metas.goals.first.goal.details.text, vocabulario.text);
    });

    testWidgets('rf23.4 el apoyo no trae propuestas', (tester) async {
      ia.reply = const ChatMessage(
        ChatAuthor.support,
        'Gracias por contarlo. Habla con alguien de confianza.',
      );
      await conversar(tester);
      await escribir(tester, 'Algo difícil');
      expect(find.textContaining('Gracias por contarlo'), findsOneWidget);
      expect(find.text('Aceptar'), findsNothing);
    });

    testWidgets('rf23.8 sin internet el mensaje se queda y se repite', (
      tester,
    ) async {
      ia.failure = CoachFailure.offline;
      await conversar(tester);
      await escribir(tester, 'Hola');
      expect(find.text('Sin internet. Tu mensaje sigue aquí.'), findsOneWidget);
      ia.failure = null;
      await tocar(tester, 'Reintentar');
      expect(find.text('Te leo.'), findsOneWidget);
      expect(find.text('Reintentar'), findsNothing);
    });

    testWidgets('rf23.7 al llegar al límite no ofrece reintentar', (
      tester,
    ) async {
      ia.failure = CoachFailure.limit;
      await conversar(tester);
      await escribir(tester, 'Hola');
      expect(find.textContaining('te espera hasta mañana'), findsOneWidget);
      expect(find.text('Reintentar'), findsNothing);
    });

    testWidgets('mientras piensa no se envía otro mensaje', (tester) async {
      ia.gate = Completer();
      await conversar(tester);
      await escribir(tester, 'Hola');
      expect(find.text('Sol está pensando…'), findsOneWidget);
      await escribir(tester, 'Otra vez');
      expect(ia.sent, hasLength(1));
      ia.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Te leo.'), findsOneWidget);
    });

    testWidgets('rf23.9 borra la conversación si se confirma', (tester) async {
      await conversar(tester);
      await escribir(tester, 'Hola');
      await tester.tap(find.byTooltip('Borrar la conversación'));
      await tester.pumpAndSettle();
      await tocar(tester, 'Ahora no');
      expect(telefono.saved, hasLength(2));
      await tester.tap(find.byTooltip('Borrar la conversación'));
      await tester.pumpAndSettle();
      await tocar(tester, 'Borrar la conversación');
      expect(telefono.saved, isEmpty);
      expect(find.text('Hola. ¿En qué te ayudo?'), findsOneWidget);
    });
  });

  group('semana', () {
    void cumplir() => metas.goals[0] = TrackedGoal(goalOf(), {
      hoy.addDays(-1): CheckInStatus.done,
      hoy.addDays(-2): CheckInStatus.done,
    });

    testWidgets('rf23.5 cuenta lo logrado y sugiere un paso', (tester) async {
      cumplir();
      await conversar(tester);
      expect(ia.summaries, 0);
      await tocar(tester, 'Ver mi semana');
      expect(ia.summaries, 1);
      expect(find.text('2 de 6'), findsOneWidget);
      expect(find.text('Leíste tres días seguidos.'), findsOneWidget);
      expect(find.text('Deja el libro sobre la almohada.'), findsOneWidget);
      await tocar(tester, 'Listo');
      expect(find.text('Hoy te quedan 19 consultas'), findsOneWidget);
    });

    testWidgets('rf23.8 sin IA quedan los números', (tester) async {
      cumplir();
      ia.failure = CoachFailure.offline;
      await conversar(tester);
      await tocar(tester, 'Ver mi semana');
      expect(find.text('2 de 6'), findsOneWidget);
      expect(find.textContaining('Tus números sí están'), findsOneWidget);
    });

    testWidgets('s98 sin nada que contar no gasta una consulta', (
      tester,
    ) async {
      await conversar(tester);
      await tocar(tester, 'Ver mi semana');
      expect(find.textContaining('recién empieza'), findsOneWidget);
      expect(ia.summaries, 0);
    });
  });

  group('orden del día', () {
    setUp(
      () => ia.steps = const [
        DayStep('mesa'),
        DayStep('meta-1', useMinimal: true),
      ],
    );

    double alto(WidgetTester tester, String texto) =>
        tester.getTopLeft(find.text(texto)).dy;

    testWidgets('rf23.6 propone, y solo cambia Hoy al aceptar', (tester) async {
      await abrir(tester);
      await tocar(tester, 'Ordenar mi día');
      expect(find.text('Te faltan 2 metas, unos 20 minutos.'), findsOneWidget);
      await tocar(tester, '45 min');
      await tocar(tester, 'Proponer un orden');
      expect(ia.minutes, [45]);
      expect(find.text('Para tus 45 min'), findsOneWidget);
      expect(find.text('Hoy, versión corta: 1 página'), findsOneWidget);
      await tocar(tester, 'Dejarlo como estaba');
      expect(telefono.order, isNull);
      expect(find.text('Tu orden de hoy'), findsNothing);

      await tocar(tester, 'Ordenar mi día');
      await tocar(tester, 'Proponer un orden');
      await tocar(tester, 'Usar este orden');
      expect(find.text('Tu orden de hoy'), findsOneWidget);
      expect(alto(tester, 'Ordenar la mesa'), lessThan(alto(tester, 'Leer')));
      expect(find.text('Hoy, versión corta: 1 página'), findsOneWidget);
      expect(metas.goals.first.goal.details.minimalVersion, '1 página');

      await tocar(tester, 'Quitar');
      expect(find.text('Tu orden de hoy'), findsNothing);
      expect(alto(tester, 'Leer'), lessThan(alto(tester, 'Ordenar la mesa')));
    });

    testWidgets('rf23.6 el orden termina a medianoche', (tester) async {
      ahora = DateTime(2026, 12, 25, 23, 59);
      telefono.order = DayOrder(hoy, ia.steps);
      await abrir(tester);
      expect(find.text('Tu orden de hoy'), findsOneWidget);
      ahora = DateTime(2026, 12, 26);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.text('Tu orden de hoy'), findsNothing);
      expect(find.text('Leer'), findsOneWidget);
    });

    testWidgets('rf23.8 sin internet lo ordena el teléfono', (tester) async {
      ia.failure = CoachFailure.offline;
      await abrir(tester);
      await tocar(tester, 'Ordenar mi día');
      await tocar(tester, 'Proponer un orden');
      expect(find.textContaining('lo ordené por importancia'), findsOneWidget);
      await tocar(tester, 'Usar este orden');
      expect(find.text('Tu orden de hoy'), findsOneWidget);
    });

    testWidgets('s98 otro tiempo va de 1 a 720 minutos', (tester) async {
      await abrir(tester);
      await tocar(tester, 'Ordenar mi día');
      await tocar(tester, 'Otro');
      await tester.enterText(find.byType(TextField), '721');
      await tocar(tester, 'Proponer un orden');
      expect(find.text('Escribe un número entre 1 y 720.'), findsOneWidget);
      expect(ia.minutes, isEmpty);
      await tester.enterText(find.byType(TextField), '90');
      await tocar(tester, 'Proponer un orden');
      expect(ia.minutes, [90]);
    });

    testWidgets('sin nada pendiente no se pregunta', (tester) async {
      for (final id in ['meta-1', 'mesa']) {
        await metas.record(
          id,
          hoy,
          (_) => const DayRecord(status: CheckInStatus.done),
        );
      }
      await abrir(tester);
      expect(find.text('Ordenar mi día'), findsNothing);
      await tester.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
      await tester.pumpAndSettle();
      await tocar(tester, 'Ordenar mi día');
      expect(find.text('Hoy ya no queda nada por ordenar.'), findsOneWidget);
    });
  });
}
