import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

enum ChallengeEnding { finished, left }

/// Un reto de días cumplidos en una meta. Un día sin cumplir solo no suma
/// (RF-19).
final class Challenge extends Equatable {
  const Challenge({
    required this.id,
    required this.goalId,
    required this.days,
    required this.startedOn,
    this.endedOn,
    this.ending,
  });

  static const lengths = [21, 30];

  final String id;
  final String goalId;
  final int days;
  final LocalDate startedOn;

  /// Nulos mientras está activo.
  final LocalDate? endedOn;
  final ChallengeEnding? ending;

  bool get isActive => ending == null;

  /// Días cumplidos desde que empezó. Terminado, ya no cambia (S-76).
  int progress(TrackedGoal goal) {
    if (ending == ChallengeEnding.finished) return days;
    final done = goal.statuses.entries.where(
      (entry) =>
          entry.value.isFulfilled &&
          entry.key >= startedOn &&
          (endedOn == null || entry.key <= endedOn!),
    );
    return min(days, done.length);
  }

  bool isComplete(TrackedGoal goal) => progress(goal) == days;

  Challenge ended(ChallengeEnding ending, LocalDate on) => Challenge(
    id: id,
    goalId: goalId,
    days: days,
    startedOn: startedOn,
    endedOn: on,
    ending: ending,
  );

  @override
  List<Object?> get props => [id, goalId, days, startedOn, endedOn, ending];
}
