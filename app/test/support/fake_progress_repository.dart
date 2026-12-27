import 'dart:async';

import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/progress/domain/achievement.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/progress.dart';
import 'package:mismetas/features/progress/domain/progress_repository.dart';
import 'package:mismetas/features/progress/domain/reward.dart';

import 'fake_goals_repository.dart';

/// Premios y retos en memoria, sobre las mismas metas que ve la app. Lo que ya
/// estaba alcanzado al empezar cuenta como celebrado.
class FakeProgressRepository implements ProgressRepository {
  FakeProgressRepository(
    this._goals, {
    this.purgedDays = 0,
    this.previousAchievements = false,
    List<Challenge> challenges = const [],
    List<Reward> rewards = const [],
  }) : challenges = [...challenges],
       rewards = [...rewards] {
    celebrated.addAll(
      Achievement.toCelebrate(_goals.goals, const {}).map((a) => a.key),
    );
  }

  final FakeGoalsRepository _goals;
  final int purgedDays;
  bool previousAchievements;
  final List<Challenge> challenges;
  final List<Reward> rewards;
  final celebrated = <AchievementKey>{};
  GoalFailure? nextFailure;
  final _changes = StreamController<void>.broadcast(sync: true);

  @override
  Stream<Progress> watch() => Stream.multi((listener) {
    void send(Object? _) => listener.add(
      Progress(
        allGoals: [..._goals.goals],
        purgedDays: purgedDays,
        challenges: [...challenges],
        rewards: [...rewards],
        celebrated: {...celebrated},
        previousAchievements: previousAchievements,
      ),
    );
    final goals = _goals.watchGoals().listen(send);
    final changes = _changes.stream.listen(send);
    listener.onCancel = () {
      unawaited(goals.cancel());
      unawaited(changes.cancel());
    };
  });

  Result<void, GoalFailure> _change(void Function() change) {
    if (nextFailure case final failure?) {
      nextFailure = null;
      return Err(failure);
    }
    change();
    _changes.add(null);
    return const Ok(null);
  }

  @override
  Future<Result<void, GoalFailure>> startChallenge(
    Challenge challenge, {
    Reward? reward,
  }) async => _change(() {
    challenges.add(challenge);
    if (reward != null) rewards.add(reward);
  });

  @override
  Future<Result<void, GoalFailure>> endChallenge(Challenge ended) async =>
      _change(
        () =>
            challenges[challenges.indexWhere((c) => c.id == ended.id)] = ended,
      );

  @override
  Future<Result<void, GoalFailure>> saveReward(Reward reward) async =>
      _change(() {
        _remove(reward);
        rewards.add(reward);
      });

  @override
  Future<Result<void, GoalFailure>> removeReward(Reward reward) async =>
      _change(() => _remove(reward));

  void _remove(Reward reward) => rewards.removeWhere(
    (r) =>
        r.goalId == reward.goalId &&
        r.milestone == reward.milestone &&
        r.challengeId == reward.challengeId,
  );

  @override
  Future<void> markCelebrated(Iterable<AchievementKey> achievements) async {
    celebrated.addAll(achievements);
    _changes.add(null);
  }

  @override
  Future<void> forgetPreviousAchievements() async {
    previousAchievements = false;
    _changes.add(null);
  }
}
