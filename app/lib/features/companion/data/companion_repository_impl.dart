import 'package:dio/dio.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/data/coach_answers.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/domain/companion.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/companion/domain/week_review.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';

typedef _Json = Map<String, dynamic>;

class CompanionRepositoryImpl implements CompanionRepository {
  const CompanionRepositoryImpl(this._dio);

  static const _common = 'remainingToday errors { code }';

  final Dio _dio;

  @override
  Future<Result<Counted<ChatMessage>, CoachFailure>> chat(
    String message,
    List<ChatMessage> history,
  ) => _ask(
    'mutation(\$message: String!, \$history: [ChatMessageInput!]!) '
    '{ r: chat(message: \$message, history: \$history) { reply supportMessage '
    'proposals { goalId suggestion $suggestionFields } $_common } }',
    _message,
    {
      'message': message,
      'history': [
        for (final m in history) {'author': m.author.wireName, 'text': m.text},
      ],
    },
  );

  @override
  Future<Result<Counted<WeekSummary>, CoachFailure>> summarizeWeek() => _ask(
    'mutation { r: summarizeWeek { text nextStep $_common } }',
    (data) => WeekSummary(
      text: data['text'] as String,
      nextStep: data['nextStep'] as String,
    ),
  );

  @override
  Future<Result<Counted<List<DayStep>>, CoachFailure>> planDay(int minutes) =>
      _ask(
        'mutation(\$minutes: Int!) { r: planDay(minutes: \$minutes) '
        '{ steps { goalId useMinimal } $_common } }',
        (data) => [
          for (final step in (data['steps'] as List).cast<_Json>())
            DayStep(
              step['goalId'] as String,
              useMinimal: step['useMinimal'] as bool,
            ),
        ],
        {'minutes': minutes},
      );

  @override
  Future<Result<int, CoachFailure>> left() async =>
      switch (await _dio.askCoach('{ coachRemaining }')) {
        Ok(:final value) => Ok(value['coachRemaining'] as int),
        Err(:final failure) => Err(failure),
      };

  Future<Result<Counted<T>, CoachFailure>> _ask<T>(
    String document,
    T Function(_Json data) read, [
    Map<String, Object?> variables = const {},
  ]) async {
    switch (await _dio.askCoach(document, variables)) {
      case Ok(:final value):
        final data = value['r'] as _Json;
        return Ok((value: read(data), left: data['remainingToday'] as int));
      case Err(:final failure):
        return Err(failure);
    }
  }

  static ChatMessage _message(_Json data) {
    if (data['supportMessage'] case final String support) {
      return ChatMessage(ChatAuthor.support, support);
    }
    return ChatMessage(
      ChatAuthor.coach,
      data['reply'] as String,
      proposals: [
        for (final p in (data['proposals'] as List).cast<_Json>())
          ChatProposal(
            suggestionOf(p['suggestion'] as _Json),
            goalId: p['goalId'] as String?,
          ),
      ],
    );
  }
}
