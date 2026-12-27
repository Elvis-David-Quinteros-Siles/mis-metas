import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/progress/domain/achievement.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/progress.dart';
import 'package:mismetas/features/progress/domain/progress_repository.dart';
import 'package:mismetas/features/progress/domain/reward.dart';

class ProgressUseCases {
  const ProgressUseCases(this._repository, this._newId, this._now);

  final ProgressRepository _repository;
  final String Function() _newId;
  final DateTime Function() _now;

  LocalDate get _today => LocalDate.of(_now());

  Stream<Progress> watch() => _repository.watch();

  /// Empieza hoy. Con [reward] vacío, el reto no lleva premio.
  Future<Result<void, GoalFailure>> startChallenge(
    String goalId,
    int days, {
    String reward = '',
  }) async {
    final challenge = Challenge(
      id: _newId(),
      goalId: goalId,
      days: days,
      startedOn: _today,
    );
    final text = reward.trim();
    if (text.runes.length > Reward.maxLength) {
      return const Err(GoalFailure.textTooLong);
    }
    return _repository.startChallenge(
      challenge,
      reward: text.isEmpty
          ? null
          : Reward(
              id: _newId(),
              goalId: goalId,
              challengeId: challenge.id,
              text: text,
            ),
    );
  }

  /// La persona lo deja, cuando quiera (RF-19.4).
  Future<Result<void, GoalFailure>> leaveChallenge(Challenge challenge) =>
      _end(challenge, ChallengeEnding.left);

  Future<Result<void, GoalFailure>> finishChallenge(Challenge challenge) =>
      _end(challenge, ChallengeEnding.finished);

  Future<Result<void, GoalFailure>> _end(
    Challenge challenge,
    ChallengeEnding ending,
  ) {
    // Al viajar, hoy puede ser antes del día en que empezó.
    final today = _today;
    final on = today < challenge.startedOn ? challenge.startedOn : today;
    return _repository.endChallenge(challenge.ended(ending, on));
  }

  Future<Result<void, GoalFailure>> saveAchievementReward(
    AchievementKey achievement,
    String text,
  ) => _saveReward(
    Reward(
      id: _newId(),
      goalId: achievement.goalId,
      milestone: achievement.milestone,
      text: text.trim(),
    ),
  );

  Future<Result<void, GoalFailure>> saveChallengeReward(
    Challenge challenge,
    String text,
  ) => _saveReward(
    Reward(
      id: _newId(),
      goalId: challenge.goalId,
      challengeId: challenge.id,
      text: text.trim(),
    ),
  );

  Future<Result<void, GoalFailure>> _saveReward(Reward reward) async {
    if (reward.text.isEmpty) return const Err(GoalFailure.textRequired);
    if (reward.text.runes.length > Reward.maxLength) {
      return const Err(GoalFailure.textTooLong);
    }
    return _repository.saveReward(reward);
  }

  Future<Result<void, GoalFailure>> enjoy(Reward reward) =>
      _repository.saveReward(reward.enjoyed(_today));

  Future<Result<void, GoalFailure>> removeReward(Reward reward) =>
      _repository.removeReward(reward);

  Future<void> markCelebrated(Iterable<AchievementKey> achievements) =>
      _repository.markCelebrated(achievements);

  Future<void> forgetPreviousAchievements() =>
      _repository.forgetPreviousAchievements();
}
