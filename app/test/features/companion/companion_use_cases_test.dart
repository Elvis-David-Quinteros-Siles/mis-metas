import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/domain/companion_use_cases.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

import '../../support/fake_companion.dart';
import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';

void main() {
  late FakeCompanion ia;
  late FakeCompanionStore telefono;
  late FakeGoalsRepository metas;
  late CompanionUseCases casos;

  final hoy = d('2026-12-25');
  const propuesta = GoalDraft(
    text: 'Leer 5 páginas',
    cue: 'Al cenar',
    minimalVersion: 'Una página',
  );

  void preparar([List<TrackedGoal> iniciales = const []]) {
    ia = FakeCompanion();
    telefono = FakeCompanionStore();
    metas = FakeGoalsRepository(iniciales);
    casos = CompanionUseCases(
      ia,
      telefono,
      GoalUseCases(metas, () => 'nueva', () => DateTime(2026, 12, 25, 10)),
    );
  }

  setUp(preparar);

  CoachFailure fallo<T>(Result<T, CoachFailure> r) =>
      (r as Err<T, CoachFailure>).failure;

  group('conversar', () {
    test('rf23.1 sin aceptar no se envía nada', () async {
      telefono.isAccepted = false;
      expect(await casos.send('Hola'), isA<Err<int, CoachFailure>>());
      expect(await casos.summarizeWeek(), isA<Err<Object, CoachFailure>>());
      await casos.offerOrder(30);
      expect(ia.sent, isEmpty);
      expect(ia.summaries, 0);
      expect(ia.minutes, isEmpty);
      expect(telefono.saved, isEmpty);
    });

    test('rf23.2 guarda el mensaje y la respuesta', () async {
      expect((await casos.send('  Hola  ') as Ok<int, CoachFailure>).value, 19);
      expect(telefono.saved.map((m) => (m.author, m.text)), [
        (ChatAuthor.person, 'Hola'),
        (ChatAuthor.coach, 'Te leo.'),
      ]);
      expect(ia.sent.single.$2, isEmpty);
    });

    test('rf23.2 un mensaje vacío o muy largo no se envía', () async {
      expect(fallo(await casos.send('  ')), CoachFailure.tooLong);
      expect(fallo(await casos.send('a' * 501)), CoachFailure.tooLong);
      expect(ia.sent, isEmpty);
      await casos.send('🌱' * 500);
      expect(ia.sent, hasLength(1));
    });

    test('rf23.8 si falla, el mensaje se queda y se puede repetir', () async {
      ia.failure = CoachFailure.offline;
      expect(fallo(await casos.send('Hola')), CoachFailure.offline);
      expect(telefono.saved.single.text, 'Hola');
      ia.failure = null;
      await casos.retry();
      expect(telefono.saved, hasLength(2));
      expect(ia.sent.last.$1, 'Hola');
      // Ya tiene respuesta: repetir no gasta otra consulta.
      await casos.retry();
      expect(ia.sent, hasLength(2));
    });

    test('la IA recibe los últimos mensajes y lo que propuso', () async {
      for (var i = 0; i < 7; i++) {
        await casos.send('Mensaje $i');
      }
      final historia = ia.sent.last.$2;
      expect(historia, hasLength(10));
      expect(historia.first.text, 'Mensaje 1');
      ia.reply = const ChatMessage(
        ChatAuthor.coach,
        'Mira',
        proposals: [ChatProposal(propuesta)],
      );
      await casos.send('Una idea');
      await casos.send('Más corta');
      expect(ia.sent.last.$2.last.text, 'Mira\n(Propuse: Leer 5 páginas)');
    });

    test('rf23.4 el mensaje de apoyo no vuelve a la IA', () async {
      ia.reply = const ChatMessage(ChatAuthor.support, 'Gracias por contarlo.');
      await casos.send('Algo difícil');
      await casos.send('Hola');
      expect(ia.sent.last.$2.map((m) => m.author), [ChatAuthor.person]);
    });

    test('rf23.9 borrar olvida también la respuesta en camino', () async {
      ia.gate = Completer();
      final envio = casos.send('Hola');
      await pumpEventQueue();
      await casos.forgetConversation();
      ia.gate!.complete();
      await envio;
      expect(telefono.saved, isEmpty);
    });
  });

  group('propuestas', () {
    Future<int> recibir(ChatProposal propuesta) async {
      ia.reply = ChatMessage(ChatAuthor.coach, 'Mira', proposals: [propuesta]);
      await casos.send('Ayúdame');
      return telefono.saved.last.id;
    }

    test('rf23.3 nada se guarda hasta aceptar, y una sola vez', () async {
      final id = await recibir(const ChatProposal(propuesta));
      expect(metas.goals, isEmpty);
      await casos.acceptProposal(id, 0);
      await casos.acceptProposal(id, 0);
      expect(metas.goals.single.goal.details.text, 'Leer 5 páginas');
      expect(
        telefono.saved.last.proposals.single.state,
        ProposalState.accepted,
      );
    });

    test('rf23.3 una descartada no se guarda', () async {
      final id = await recibir(const ChatProposal(propuesta));
      await casos.decide(id, 0, ProposalState.discarded);
      await casos.acceptProposal(id, 0);
      expect(metas.goals, isEmpty);
    });

    test('rf23.3 un cambio conserva lo demás de la meta', () async {
      preparar([
        TrackedGoal(
          goalOf(
            days: {1, 5},
            dayPart: DayPart.night,
            why: 'Me relaja',
            measure: const Minutes(20),
            important: true,
          ),
          const {},
        ),
      ]);
      final id = await recibir(const ChatProposal(propuesta, goalId: 'meta-1'));
      await casos.acceptProposal(id, 0);
      final meta = metas.goals.single.goal;
      expect(meta.details.text, 'Leer 5 páginas');
      expect(meta.details.cue, 'Al cenar');
      expect(meta.details.minimalVersion, 'Una página');
      expect(meta.details.why, 'Me relaja');
      expect(meta.details.dayPart, DayPart.night);
      expect(meta.details.measure, const Minutes(20));
      expect(meta.details.important, isTrue);
      expect(meta.daysOn(hoy), {1, 5});
    });

    test('rf23.3 un cambio no borra lo que la propuesta no dice', () {
      const propia = GoalDraft(
        text: 'Leer',
        cue: 'Al cenar',
        minimalVersion: 'Una página',
      );
      expect(
        const ChatProposal(GoalDraft(text: 'Leer algo')).appliedTo(propia),
        propia.copyWith(text: 'Leer algo'),
      );
    });

    test('rf23.3 si no se pudo guardar, sigue pendiente', () async {
      final id = await recibir(const ChatProposal(propuesta, goalId: 'otra'));
      final guardado = await casos.acceptProposal(id, 0);
      expect((guardado as Err).failure, GoalFailure.notFound);
      expect(telefono.saved.last.proposals.single.state, ProposalState.pending);
    });
  });

  group('semana', () {
    test('rf23.8 los números se calculan sin internet', () async {
      preparar([
        TrackedGoal(
          goalOf(),
          {
            hoy.addDays(-1): CheckInStatus.done,
            hoy.addDays(-2): CheckInStatus.minimal,
            hoy.addDays(-9): CheckInStatus.done,
          },
          skipped: {hoy.addDays(-3)},
          restDays: {hoy.addDays(-4)},
        ),
        // Creada hoy y sin marcar: todavía no tiene números.
        TrackedGoal(goalOf(id: 'b', createdOn: '2026-12-25'), const {}),
      ]);
      final numeros = await casos.weekNumbers();
      expect(numeros.done, 2);
      final semana = numeros.goals.single;
      expect((semana.done, semana.due), (2, 4));
    });

    test('s98 lo anterior a «Empezar de nuevo» no se recuerda', () async {
      preparar([TrackedGoal(goalOf(restartedOn: hoy.addDays(-1)), const {})]);
      expect((await casos.weekNumbers()).goals.single.due, 1);
    });
  });

  group('orden del día', () {
    TrackedGoal meta(
      String id, {
      DayPart momento = DayPart.anytime,
      bool importante = false,
      String? minima,
    }) => TrackedGoal(
      goalOf(
        id: id,
        dayPart: momento,
        important: importante,
        minimalVersion: minima,
        createdOn: '2026-12-25',
      ),
      const {},
    );

    test('rf23.8 sin IA van primero las importantes y por momento', () async {
      preparar([
        meta('libre'),
        meta('noche', momento: DayPart.night),
        meta('mañana', momento: DayPart.morning),
        meta('clave', momento: DayPart.night, importante: true),
      ]);
      ia.failure = CoachFailure.offline;
      final oferta = await casos.offerOrder(30);
      expect(oferta.failure, CoachFailure.offline);
      expect(oferta.order.steps.map((s) => s.goalId), [
        'clave',
        'mañana',
        'noche',
        'libre',
      ]);
    });

    test('rf23.6 el orden de la IA se ajusta a lo que falta aquí', () async {
      preparar([meta('a', minima: 'Poco'), meta('b'), meta('c')]);
      await metas.record(
        'c',
        hoy,
        (_) => const DayRecord(status: CheckInStatus.done),
      );
      ia.steps = const [
        DayStep('c'),
        DayStep('ajena'),
        DayStep('b', useMinimal: true),
        DayStep('b'),
      ];
      final oferta = await casos.offerOrder(5000);
      expect(ia.minutes, [720]);
      expect(oferta.left, 19);
      // «b» no tiene versión mínima, y «a» se había olvidado.
      expect(oferta.order.steps, const [DayStep('b'), DayStep('a')]);
    });

    test('rf23.6 marcar una meta no la mueve de su sitio', () {
      final hecha = TrackedGoal(goalOf(id: 'a'), {hoy: CheckInStatus.done});
      final orden = DayOrder(hoy, const [DayStep('b'), DayStep('a')]);
      expect(
        orden
            .arrange([hecha, meta('nueva'), meta('b')])
            .map((o) => (o.goal.goal.id, o.number)),
        [('b', 1), ('a', 2), ('nueva', null)],
      );
    });

    test('rf23.6 ofrecer un orden no cambia nada hasta aceptarlo', () async {
      preparar([meta('a')]);
      final oferta = await casos.offerOrder(30);
      expect(telefono.order, isNull);
      await casos.useOrder(oferta.order);
      expect(await casos.watchOrder().first, oferta.order);
      expect(oferta.order.date, hoy);
      await casos.forgetOrder();
      expect(telefono.order, isNull);
    });
  });
}
