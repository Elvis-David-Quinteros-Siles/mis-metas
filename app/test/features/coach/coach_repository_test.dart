import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/data/coach_repository_impl.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/goals/domain/goal.dart';

import '../../support/fake_coach.dart';
import '../../support/fake_http.dart';

void main() {
  late FakeHttp http;
  late CoachRepositoryImpl coach;

  const deseo = Wish(
    text: ' Aprender inglés ',
    why: '',
    availableAt: DayPart.night,
  );

  void responde(String operacion, Map<String, Object?> datos) =>
      http.routes['/graphql'] = (_) async => (
        200,
        {
          'data': {
            operacion: {
              'suggestions': <Object>[],
              'errors': <Object>[],
              'supportMessage': null,
              ...datos,
            },
          },
        },
      );

  setUp(() {
    http = FakeHttp();
    coach = CoachRepositoryImpl(
      Dio(BaseOptions(baseUrl: 'http://servidor'))..httpClientAdapter = http,
    );
  });

  CoachFailure fallo(Result<CoachAnswer, CoachFailure> r) =>
      (r as Err<CoachAnswer, CoachFailure>).failure;

  test('rf09.2 recibe cada propuesta con todos sus datos', () async {
    responde('suggestGoals', {
      'suggestions': [
        {
          'text': 'Escuchar inglés 10 minutos',
          'days': ['MON', 'WED'],
          'dayPart': 'NIGHT',
          'cue': 'Después de cenar',
          'minimalVersion': 'Aprender 1 palabra',
        },
      ],
    });
    final respuesta = await coach.suggest(deseo);
    expect(
      (respuesta as Ok<CoachAnswer, CoachFailure>).value,
      const CoachProposals([idiomas]),
    );
    final enviado = http.requests.single.data as Map;
    expect((enviado['variables'] as Map)['input'], {
      'wish': 'Aprender inglés',
      'why': null,
      'availableAt': 'NIGHT',
    });
  });

  test('rf10.1 para mejorar solo envía el texto y el porqué', () async {
    responde('improveGoal', {
      'suggestions': [
        {
          'text': 'Leer 10 páginas',
          'days': ['MON'],
          'dayPart': 'ANYTIME',
          'cue': null,
          'minimalVersion': null,
        },
      ],
    });
    expect(
      await coach.improve('Leer', 'Me relaja'),
      isA<Ok<CoachAnswer, CoachFailure>>(),
    );
    final enviado = http.requests.single.data as Map;
    expect((enviado['variables'] as Map)['input'], {
      'text': 'Leer',
      'why': 'Me relaja',
    });
  });

  test('rf09.5 un mensaje de apoyo llega sin metas', () async {
    responde('suggestGoals', {'supportMessage': 'Habla con alguien'});
    final respuesta = await coach.suggest(deseo);
    expect(
      (respuesta as Ok<CoachAnswer, CoachFailure>).value,
      const CoachSupport('Habla con alguien'),
    );
  });

  test('rf09.4 cada error tiene su motivo', () async {
    for (final (codigo, motivo) in [
      ('AI_LIMIT', CoachFailure.limit),
      ('AI_UNAVAILABLE', CoachFailure.unavailable),
      ('VALIDATION', CoachFailure.tooLong),
    ]) {
      responde('suggestGoals', {
        'errors': [
          {'code': codigo},
        ],
      });
      expect(fallo(await coach.suggest(deseo)), motivo);
    }
    http.routes['/graphql'] = (_) async => (500, null);
    expect(fallo(await coach.suggest(deseo)), CoachFailure.unavailable);
    http.offline = true;
    expect(fallo(await coach.suggest(deseo)), CoachFailure.offline);
  });

  test('rf09.4 deja de esperar a los 20 segundos', () {
    fakeAsync((reloj) {
      http.routes['/graphql'] = (_) async {
        await Future<void>.delayed(const Duration(minutes: 1));
        return (200, null);
      };
      Result<CoachAnswer, CoachFailure>? respuesta;
      coach.suggest(deseo).then((r) => respuesta = r);
      reloj.elapse(const Duration(seconds: 19));
      expect(respuesta, isNull);
      reloj.elapse(const Duration(seconds: 2));
      expect(fallo(respuesta!), CoachFailure.unavailable);
      reloj.elapse(const Duration(minutes: 2));
    });
  });
}
