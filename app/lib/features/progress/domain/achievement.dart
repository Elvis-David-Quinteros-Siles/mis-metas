import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

typedef AchievementKey = ({String goalId, int milestone});

/// Un logro de una meta, alcanzado o no (RF-18.3). No se guarda: se calcula.
final class Achievement extends Equatable {
  const Achievement({
    required this.goalId,
    required this.milestone,
    required this.remaining,
    this.reachedOn,
  });

  static const milestones = [7, 30, 100];

  static List<Achievement> of(TrackedGoal goal) {
    final dates = [
      for (final MapEntry(:key, :value) in goal.statuses.entries)
        if (value.isFulfilled) key,
    ]..sort();
    return [
      for (final milestone in milestones)
        Achievement(
          goalId: goal.goal.id,
          milestone: milestone,
          remaining: milestone > dates.length ? milestone - dates.length : 0,
          reachedOn: milestone > dates.length ? null : dates[milestone - 1],
        ),
    ];
  }

  /// Lo alcanzado que este teléfono todavía no celebró (RF-18.4, S-63).
  static List<Achievement> toCelebrate(
    Iterable<TrackedGoal> goals,
    Set<AchievementKey> celebrated,
  ) => [
    for (final goal in goals)
      if (goal.goal.deletedAt == null)
        for (final achievement in of(goal))
          if (achievement.isReached && !celebrated.contains(achievement.key))
            achievement,
  ];

  final String goalId;
  final int milestone;

  /// Días que faltan; 0 si ya se alcanzó.
  final int remaining;
  final LocalDate? reachedOn;

  bool get isReached => reachedOn != null;
  AchievementKey get key => (goalId: goalId, milestone: milestone);

  @override
  List<Object?> get props => [goalId, milestone, remaining, reachedOn];
}
