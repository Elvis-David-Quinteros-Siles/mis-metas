import 'dart:async';

import 'package:dio/dio.dart';
import 'package:mismetas/core/network.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

/// RF-09.4. El servidor responde antes, a los 18 s (S-22).
const _limit = Duration(seconds: 20);

extension AskCoach on Dio {
  /// Pregunta a la IA por medio del servidor. Los errores de cada operación
  /// también son una falla.
  Future<Result<Map<String, dynamic>, CoachFailure>> askCoach(
    String document, [
    Map<String, Object?> variables = const {},
  ]) async {
    try {
      final data = await graphQl(document, variables, _limit).timeout(_limit);
      for (final answer in data.values) {
        if (answer case {'errors': [{'code': final String code}, ...]}) {
          return Err(switch (code) {
            'AI_LIMIT' => CoachFailure.limit,
            'VALIDATION' => CoachFailure.tooLong,
            _ => CoachFailure.unavailable,
          });
        }
      }
      return Ok(data);
    } on DioException catch (e) {
      final slow = e.type == DioExceptionType.receiveTimeout;
      return Err(
        e.isOffline && !slow ? CoachFailure.offline : CoachFailure.unavailable,
      );
    } on Exception {
      return const Err(CoachFailure.unavailable);
    }
  }
}

const suggestionFields = '{ text days dayPart cue minimalVersion }';

GoalDraft suggestionOf(Map<String, dynamic> goal) => GoalDraft(
  text: goal['text'] as String,
  days: {
    for (final day in goal['days'] as List)
      weekdayNames.indexOf(day as String) + 1,
  },
  dayPart: enumOf(DayPart.values, goal['dayPart'] as String),
  cue: goal['cue'] as String? ?? '',
  minimalVersion: goal['minimalVersion'] as String? ?? '',
);
