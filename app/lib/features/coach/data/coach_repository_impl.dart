import 'package:dio/dio.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/data/coach_answers.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';

class CoachRepositoryImpl implements CoachRepository {
  const CoachRepositoryImpl(this._dio);

  static const _payload =
      '{ suggestions $suggestionFields '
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
    final answer = await _dio.askCoach(
      'mutation(\$input: $type!) '
      '{ $operation(input: \$input) $_payload }',
      {'input': input},
    );
    return switch (answer) {
      Ok(:final value) => Ok(_answer(value[operation] as Map<String, dynamic>)),
      Err(:final failure) => Err(failure),
    };
  }

  static CoachAnswer _answer(Map<String, dynamic> data) {
    if (data['supportMessage'] case final String message) {
      return CoachSupport(message);
    }
    return CoachProposals([
      for (final goal
          in (data['suggestions'] as List).cast<Map<String, dynamic>>())
        suggestionOf(goal),
    ]);
  }

  static String? _optional(String value) =>
      value.trim().isEmpty ? null : value.trim();
}
