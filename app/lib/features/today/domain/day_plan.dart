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

/// Las metas que tocan en una fecha, agrupadas por momento (RF-04.1).
final class DayPlan extends Equatable {
  const DayPlan({
    required this.date,
    required this.rescue,
    required this.sections,
    required this.done,
    required this.total,
    this.completed = const [],
    this.off = const [],
    this.isRest = false,
  });

  factory DayPlan.of(
    List<TrackedGoal> goals,
    LocalDate date, {
    required LocalDate today,
  }) {
    final due = goals.where((g) => g.isDueOn(date));
    final available = goals.where((g) => g.isAvailableOn(date));
    final completed = [...available.where((g) => g.isWeekCompleteOn(date))];
    final rescue = [
      if (date == today) ...due.where((g) => g.needsRescue(today)),
    ];
    final others = [
      ...available.where((g) => !rescue.contains(g) && !completed.contains(g)),
    ];
    return DayPlan(
      date: date,
      rescue: rescue,
      sections: [
        for (final part in DayPart.values)
          if (others.where((g) => g.goal.details.dayPart == part)
              case final group when group.isNotEmpty)
            // Las importantes primero, y cada grupo en su orden (RF-22.1).
            DaySection(part, [
              ...group.where((g) => g.goal.details.important),
              ...group.where((g) => !g.goal.details.important),
            ]),
      ],
      done: due.where((g) => g.isFulfilledOn(date)).length,
      total: due.length,
      completed: completed,
      off: goals.where((g) => g.isOffOn(date)).toList(),
      isRest: goals.any((g) => g.restDays.contains(date)),
    );
  }

  final LocalDate date;

  /// Las metas en rescate van primero (RF-04.4). Solo hoy.
  final List<TrackedGoal> rescue;
  final List<DaySection> sections;

  /// Cumplidas entre las que se esperaban. Una meta de veces por semana o un
  /// hábito para dejar entra en las dos cifras al marcarse (RF-27.5, RF-28.2).
  final int done;
  final int total;

  /// Las de veces por semana que ya llegaron. Se pueden seguir marcando
  /// (RF-27.2).
  final List<TrackedGoal> completed;

  /// Las que no tocan por descanso o «Hoy no puedo» (RF-16.2).
  final List<TrackedGoal> off;

  /// Si la persona tomó un descanso ese día (RF-16.1).
  final bool isRest;

  /// Las que se pueden marcar, en el orden en que se ven.
  List<TrackedGoal> get goals => [
    ...rescue,
    for (final s in sections) ...s.goals,
    ...completed,
  ];

  /// De ellas, las que siguen abiertas.
  List<TrackedGoal> get pending => [
    for (final goal in goals)
      if (goal.isOpenOn(date)) goal,
  ];

  double get progress => total == 0 ? 0 : done / total;

  bool get isComplete => total > 0 && done == total;

  @override
  List<Object?> get props => [
    date,
    rescue,
    sections,
    done,
    total,
    completed,
    off,
    isRest,
  ];
}

/// Hoy y los 6 días anteriores, del más antiguo al más reciente.
List<DayPlan> weekOf(List<TrackedGoal> goals, LocalDate today) => [
  for (var back = 6; back >= 0; back--)
    DayPlan.of(goals, today.addDays(-back), today: today),
];
