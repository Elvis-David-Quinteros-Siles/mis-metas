import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

/// Una meta en su lugar. [number] es nulo si no estaba en el orden.
typedef OrderedGoal = ({TrackedGoal goal, int? number, bool useMinimal});

final class DayStep extends Equatable {
  const DayStep(this.goalId, {this.useMinimal = false});

  final String goalId;

  /// Hoy conviene hacer su versión mínima.
  final bool useMinimal;

  @override
  List<Object?> get props => [goalId, useMinimal];
}

/// El orden de las metas de una fecha. Vale solo ese día (RF-23.6).
final class DayOrder extends Equatable {
  const DayOrder(this.date, this.steps);

  /// Sin IA: las importantes primero y después por momento (RF-23.8).
  factory DayOrder.byImportance(List<TrackedGoal> pending, LocalDate date) {
    int rank(TrackedGoal goal) {
      final details = goal.goal.details;
      return (details.important ? 0 : 10) + details.dayPart.index;
    }

    final ranked = [
      for (final (place, goal) in pending.indexed) (rank(goal), place, goal),
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return DayOrder(date, [
      for (final (_, _, goal) in ranked) DayStep(goal.goal.id),
    ]);
  }

  final LocalDate date;
  final List<DayStep> steps;

  /// Cada meta de [pending] una sola vez: el teléfono puede saber algo que el
  /// servidor todavía no.
  DayOrder fittedTo(List<TrackedGoal> pending) {
    final byId = {for (final goal in pending) goal.goal.id: goal};
    final seen = <String>{};
    return DayOrder(date, [
      for (final step in steps)
        if (byId[step.goalId] case final goal? when seen.add(step.goalId))
          DayStep(
            step.goalId,
            useMinimal:
                step.useMinimal && goal.goal.details.minimalVersion != null,
          ),
      for (final id in byId.keys)
        if (!seen.contains(id)) DayStep(id),
    ]);
  }

  /// Las metas de [due] en este orden. Marcar una no la mueve de sitio, y las
  /// que no están en el orden van al final.
  List<OrderedGoal> arrange(Iterable<TrackedGoal> due) {
    final left = {for (final goal in due) goal.goal.id: goal};
    return [
      for (final (index, step) in steps.indexed)
        if (left.remove(step.goalId) case final goal?)
          (goal: goal, number: index + 1, useMinimal: step.useMinimal),
      for (final goal in left.values)
        (goal: goal, number: null, useMinimal: false),
    ];
  }

  @override
  List<Object?> get props => [date, steps];
}
