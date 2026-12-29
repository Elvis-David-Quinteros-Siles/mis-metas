import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/companion/data/companion_repository_impl.dart';
import 'package:mismetas/features/companion/data/companion_store_impl.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';

import '../../support/fake_coach.dart';
import '../../support/fake_http.dart';
import '../../support/goals.dart';

void main() {
  group('servidor', () {
    late FakeHttp http;
    late CompanionRepositoryImpl ia;

    void responde(Map<String, Object?> datos) =>
        http.routes['/graphql'] = (_) async => (
          200,
          {
            'data': {
              'r': {'errors': <Object>[], 'remainingToday': 7, ...datos},
            },
          },
        );

    setUp(() {
      http = FakeHttp();
      ia = CompanionRepositoryImpl(
        Dio(BaseOptions(baseUrl: 'http://servidor'))..httpClientAdapter = http,
      );
    });

    Map<String, dynamic> enviado() =>
        (http.requests.last.data as Map)['variables'] as Map<String, dynamic>;

    test('rf23.2 envía el mensaje y recibe las propuestas', () async {
      responde({
        'reply': 'Mira',
        'supportMessage': null,
        'proposals': [
          {
            'goalId': 'meta-1',
            'suggestion': {
              'text': 'Escuchar inglés 10 minutos',
              'days': ['MON', 'WED'],
              'dayPart': 'NIGHT',
              'cue': 'Después de cenar',
              'minimalVersion': 'Aprender 1 palabra',
            },
          },
        ],
      });
      final respuesta = await ia.chat('Hola', const [
        ChatMessage(ChatAuthor.coach, 'Dime'),
      ]);
      final (
        :value,
        :left,
      ) = (respuesta as Ok<({ChatMessage value, int left}), CoachFailure>)
          .value;
      expect(left, 7);
      expect(value.author, ChatAuthor.coach);
      expect(value.proposals, const [ChatProposal(idiomas, goalId: 'meta-1')]);
      expect(enviado(), {
        'message': 'Hola',
        'history': [
          {'author': 'COACH', 'text': 'Dime'},
        ],
      });
    });

    test('rf23.4 un mensaje de peligro llega como apoyo', () async {
      responde({
        'reply': null,
        'supportMessage': 'Gracias por contarlo.',
        'proposals': <Object>[],
      });
      final respuesta = await ia.chat('Algo', const []);
      expect((respuesta as Ok).value, (
        value: const ChatMessage(ChatAuthor.support, 'Gracias por contarlo.'),
        left: 7,
      ));
    });

    test('rf23.6 recibe el orden del día', () async {
      responde({
        'steps': [
          {'goalId': 'a', 'useMinimal': true},
        ],
      });
      final respuesta = await ia.planDay(30);
      expect(enviado(), {'minutes': 30});
      expect(
        (respuesta as Ok<({List<DayStep> value, int left}), CoachFailure>)
            .value
            .value,
        const [DayStep('a', useMinimal: true)],
      );
    });

    test('rf23.7 distingue el límite de una falla', () async {
      responde({
        'errors': [
          {'code': 'AI_LIMIT'},
        ],
      });
      expect((await ia.summarizeWeek() as Err).failure, CoachFailure.limit);
      http.routes['/graphql'] = (_) async => (
        200,
        {
          'data': {'coachRemaining': 3},
        },
      );
      expect((await ia.left() as Ok<int, CoachFailure>).value, 3);
    });
  });

  group('teléfono', () {
    late AppDatabase base;
    late CompanionStoreImpl telefono;

    setUp(() {
      base = AppDatabase(NativeDatabase.memory());
      telefono = CompanionStoreImpl(base);
    });
    tearDown(() => base.close());

    test('rf23.3 recuerda la conversación y lo decidido', () async {
      await telefono.add(const ChatMessage(ChatAuthor.person, 'Hola'));
      await telefono.add(
        const ChatMessage(
          ChatAuthor.coach,
          'Mira',
          proposals: [ChatProposal(idiomas), ChatProposal(vocabulario)],
        ),
      );
      final recibido = (await telefono.messages()).last;
      expect(recibido.proposals, const [
        ChatProposal(idiomas),
        ChatProposal(vocabulario),
      ]);
      await telefono.update(recibido.withProposal(1, ProposalState.discarded));
      final guardado = (await telefono.watchMessages().first).last;
      expect(guardado.proposals.map((p) => p.state), [
        ProposalState.pending,
        ProposalState.discarded,
      ]);
      await telefono.forgetMessages();
      expect(await telefono.messages(), isEmpty);
    });

    test('rf23.6 recuerda el orden aceptado', () async {
      expect(await telefono.watchOrder().first, isNull);
      final orden = DayOrder(d('2026-12-25'), const [
        DayStep('a', useMinimal: true),
        DayStep('b'),
      ]);
      await telefono.saveOrder(orden);
      expect(await telefono.watchOrder().first, orden);
      await telefono.forgetOrder();
      expect(await telefono.watchOrder().first, isNull);
    });
  });
}
