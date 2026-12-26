import 'dart:async';

import 'package:dio/dio.dart';
import 'package:mismetas/core/network.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

class CoachRepositoryImpl implements CoachRepository {
  const CoachRepositoryImpl(this._dio);

  /// RF-09.4. El servidor responde antes, a los 18 s (S-22).
  static const _limit = Duration(seconds: 20);

  static const _payload =
      '{ suggestions { text days dayPart cue minimalVersion } '
      'errors { code } supportMessage }';

  final Dio _dio;

  @override
  Future<Result<CoachAnswer, CoachFailure>> suggest(Wish wish) =>
      _ask('suggestGoals', 'SuggestGoalsInput', {
        'wish': wish.text.trim(),
        'why': _optional(wish.why),
        'availableAt': wish.availableAt.wireName,
      });

  @override
  Future<Result<CoachAnswer, CoachFailure>> improve(String text, String why) =>
      _ask('improveGoal', 'ImproveGoalInput', {
        'text': text.trim(),
        'why': _optional(why),
      });

  Future<Result<CoachAnswer, CoachFailure>> _ask(
    String operation,
    String type,
    Map<String, Object?> input,
  ) async {
    try {
      final data = await _dio
          .graphQl(
            'mutation(\$input: $type!) '
            '{ $operation(input: \$input) $_payload }',
            {'input': input},
            _limit,
          )
          .timeout(_limit);
      return _answer(data[operation] as Map<String, dynamic>);
    } on DioException catch (e) {
      final slow = e.type == DioExceptionType.receiveTimeout;
      return Err(
        e.isOffline && !slow ? CoachFailure.offline : CoachFailure.unavailable,
      );
    } on Exception {
      return const Err(CoachFailure.unavailable);
    }
  }

  static Result<CoachAnswer, CoachFailure> _answer(Map<String, dynamic> data) {
    if (data['errors'] case [{'code': final String code}, ...]) {
      return Err(switch (code) {
        'AI_LIMIT' => CoachFailure.limit,
        'VALIDATION' => CoachFailure.tooLong,
        _ => CoachFailure.unavailable,
      });
    }
    if (data['supportMessage'] case final String message) {
      return Ok(CoachSupport(message));
    }
    return Ok(
      CoachProposals([
        for (final goal
            in (data['suggestions'] as List).cast<Map<String, dynamic>>())
          GoalDraft(
            text: goal['text'] as String,
            days: {
              for (final day in goal['days'] as List)
                weekdayNames.indexOf(day as String) + 1,
            },
            dayPart: enumOf(DayPart.values, goal['dayPart'] as String),
            cue: goal['cue'] as String? ?? '',
            minimalVersion: goal['minimalVersion'] as String? ?? '',
          ),
      ]),
    );
  }

  static String? _optional(String value) =>
      value.trim().isEmpty ? null : value.trim();
}
