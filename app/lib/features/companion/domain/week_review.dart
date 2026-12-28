import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

/// Lo que escribe la IA sobre la semana (RF-23.5).
final class WeekSummary extends Equatable {
  const WeekSummary({required this.text, required this.nextStep});

  final String text;
  final String nextStep;

  @override
  List<Object?> get props => [text, nextStep];

  @override
  bool get stringify => false;
}

typedef GoalWeek = ({TrackedGoal goal, int done, int due});

/// Los números de los últimos 7 días, que se calculan sin internet (RF-23.8).
final class WeekNumbers extends Equatable {
  const WeekNumbers(this.goals);

  /// Hoy solo cuenta si la meta ya se cumplió, y lo anterior a «Empezar de
  /// nuevo» no se recuerda (S-98).
  factory WeekNumbers.of(List<TrackedGoal> goals, LocalDate today) {
    GoalWeek count(TrackedGoal goal) {
      final from = goal.goal.restartedOn;
      final days = [for (var back = 6; back >= 0; back--) today.addDays(-back)]
          .where((d) => from == null || d >= from);
      return (
        goal: goal,
        done: days.where(goal.isFulfilledOn).length,
        due: days
            .where(
              (d) => goal.isFulfilledOn(d) || (d != today && goal.isDueOn(d)),
            )
            .length,
      );
    }

    return WeekNumbers([
      for (final goal in goals)
        if (count(goal) case final week when week.due > 0) week,
    ]);
  }

  /// Solo las metas que tocaron o se cumplieron.
  final List<GoalWeek> goals;

  int get done => goals.fold(0, (sum, week) => sum + week.done);

  @override
  List<Object?> get props => [goals];
}
