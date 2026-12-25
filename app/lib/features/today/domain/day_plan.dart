import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

final class DaySection extends Equatable {
  const DaySection(this.part, this.goals);

  final DayPart part;
  final List<TrackedGoal> goals;

  @override
  List<Object?> get props => [part, goals];
}

/// Las metas programadas para una fecha, agrupadas por momento (RF-04.1).
final class DayPlan extends Equatable {
  const DayPlan({
    required this.date,
    required this.sections,
    required this.done,
    required this.total,
  });

  factory DayPlan.of(List<TrackedGoal> goals, LocalDate date) {
    final scheduled = goals.where((g) => g.goal.isScheduledOn(date)).toList();
    return DayPlan(
      date: date,
      sections: [
        for (final part in DayPart.values)
          if (scheduled.where((g) => g.goal.details.dayPart == part).toList()
              case final group when group.isNotEmpty)
            DaySection(part, group),
      ],
      done: scheduled.where((g) => g.isFulfilledOn(date)).length,
      total: scheduled.length,
    );
  }

  final LocalDate date;
  final List<DaySection> sections;
  final int done;
  final int total;

  double get progress => total == 0 ? 0 : done / total;

  bool get isComplete => total > 0 && done == total;

  @override
  List<Object?> get props => [date, sections, done, total];
}

/// Hoy y los 6 días anteriores, del más antiguo al más reciente.
List<DayPlan> weekOf(List<TrackedGoal> goals, LocalDate today) => [
  for (var back = 6; back >= 0; back--) DayPlan.of(goals, today.addDays(-back)),
];
