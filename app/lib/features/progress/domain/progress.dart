import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/progress/domain/achievement.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/plant.dart';
import 'package:mismetas/features/progress/domain/reward.dart';

/// Todo lo que hace falta para la planta, los logros, los premios y los retos.
final class Progress extends Equatable {
  const Progress({
    this.allGoals = const [],
    this.purgedDays = 0,
    this.challenges = const [],
    this.rewards = const [],
    this.celebrated = const {},
    this.previousAchievements = false,
  });

  /// También las de «Borradas»: sus días cuentan para la planta (S-65).
  final List<TrackedGoal> allGoals;
  final int purgedDays;
  final List<Challenge> challenges;
  final List<Reward> rewards;

  /// Logros que este teléfono ya celebró.
  final Set<AchievementKey> celebrated;

  /// Falta contar que ya había logros al actualizar la app (S-64).
  final bool previousAchievements;

  Plant get plant => Plant.of(allGoals, purgedDays: purgedDays);

  List<TrackedGoal> get goals => [
    for (final goal in allGoals)
      if (goal.goal.deletedAt == null) goal,
  ];

  int get reachedAchievements => goals
      .expand(Achievement.of)
      .where((achievement) => achievement.isReached)
      .length;

  List<Achievement> get toCelebrate =>
      Achievement.toCelebrate(allGoals, celebrated);

  TrackedGoal? goal(String id) =>
      goals.where((goal) => goal.goal.id == id).firstOrNull;

  Challenge? activeChallenge(String goalId) => challenges
      .where((challenge) => challenge.goalId == goalId && challenge.isActive)
      .firstOrNull;

  /// Retos que llegaron a su último día y falta terminar (RF-19.5).
  List<Challenge> get completed => [
    for (final challenge in challenges)
      if (challenge.isActive)
        if (goal(challenge.goalId) case final goal?)
          if (challenge.isComplete(goal)) challenge,
  ];

  Reward? rewardOf(AchievementKey achievement) => rewards
      .where(
        (reward) =>
            reward.goalId == achievement.goalId &&
            reward.milestone == achievement.milestone,
      )
      .firstOrNull;

  /// Ya se llegó a su logro o se terminó su reto (RF-18.5).
  bool isEarned(Reward reward) =>
      reward.enjoyedOn != null ||
      switch (reward.challengeId) {
        final id? => challenges.any(
          (c) => c.id == id && c.ending == ChallengeEnding.finished,
        ),
        null => switch (goal(reward.goalId)) {
          final goal? => goal.fulfilledDays >= reward.milestone!,
          null => false,
        },
      };

  /// Primero los que se pueden disfrutar ya. Sin los de retos que se dejaron.
  List<Reward> rewardsFor(String goalId) {
    final left = {
      for (final challenge in challenges)
        if (challenge.ending == ChallengeEnding.left) challenge.id,
    };
    int place(Reward reward) => reward.enjoyedOn != null
        ? 2
        : isEarned(reward)
        ? 0
        : 1;
    return [
      for (final reward in rewards)
        if (reward.goalId == goalId && !left.contains(reward.challengeId))
          reward,
    ]..sort((a, b) {
      final byPlace = place(a).compareTo(place(b));
      if (byPlace != 0) return byPlace;
      final byDays = (a.milestone ?? 0).compareTo(b.milestone ?? 0);
      return byDays != 0 ? byDays : a.id.compareTo(b.id);
    });
  }

  Reward? rewardOfChallenge(String challengeId) =>
      rewards.where((r) => r.challengeId == challengeId).firstOrNull;

  @override
  List<Object?> get props => [
    allGoals,
    purgedDays,
    challenges,
    rewards,
    celebrated,
    previousAchievements,
  ];

  @override
  bool get stringify => false;
}
