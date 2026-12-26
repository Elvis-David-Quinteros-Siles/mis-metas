import 'dart:async';

import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

const idiomas = GoalDraft(
  text: 'Escuchar inglés 10 minutos',
  days: {1, 3},
  dayPart: DayPart.night,
  cue: 'Después de cenar',
  minimalVersion: 'Aprender 1 palabra',
);
const vocabulario = GoalDraft(
  text: 'Anotar 3 palabras nuevas',
  cue: 'Después de desayunar',
  minimalVersion: 'Anotar 1 palabra',
);

/// La IA de las pruebas: responde lo que se le indique.
class FakeCoach implements CoachRepository {
  Result<CoachAnswer, CoachFailure> answer = const Ok(
    CoachProposals([idiomas, vocabulario]),
  );
  final wishes = <Wish>[];
  final improved = <String>[];

  /// Mientras no se complete, sigue pensando.
  Completer<void>? gate;

  @override
  Future<Result<CoachAnswer, CoachFailure>> suggest(Wish wish) async {
    wishes.add(wish);
    await gate?.future;
    return answer;
  }

  @override
  Future<Result<CoachAnswer, CoachFailure>> improve(
    String text,
    String why,
  ) async {
    improved.add(text);
    await gate?.future;
    return answer;
  }
}
