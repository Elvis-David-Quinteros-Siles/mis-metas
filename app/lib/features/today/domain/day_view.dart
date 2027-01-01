import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/planner/domain/day_agenda.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';

/// Algo que puede ir primero en un día: una meta, una tarea o un paso.
sealed class FirstThing extends Equatable {
  const FirstThing();

  String get id;

  @override
  bool get stringify => false;
}

final class FirstGoal extends FirstThing {
  const FirstGoal(this.goal);

  final TrackedGoal goal;

  @override
  String get id => goal.goal.id;

  @override
  List<Object?> get props => [goal];
}

final class FirstEntry extends FirstThing {
  const FirstEntry(this.entry);

  final AgendaEntry entry;

  @override
  String get id => entry.id;

  @override
  List<Object?> get props => [entry];
}

/// Cómo se ve un día: rescate, lo elegido, las metas y las tareas (RF-31.7).
final class DayView extends Equatable {
  const DayView._({
    required this.rescue,
    required this.first,
    required this.sections,
    required this.entries,
  });

  /// [focus] son los id elegidos, en orden. Los que no están ese día se
  /// ignoran, y una meta en rescate se queda en su sitio (S-139).
  factory DayView.of(
    DayPlan plan,
    DayAgenda agenda, {
    List<String> focus = const [],
  }) {
    final things = {for (final thing in _things(plan, agenda)) thing.id: thing};
    final first = [for (final id in focus) ?things.remove(id)];
    final chosen = {for (final thing in first) thing.id};
    return DayView._(
      rescue: plan.rescue,
      first: first,
      sections: [
        for (final section in plan.sections)
          if (section.goals.where((g) => !chosen.contains(g.goal.id)).toList()
              case final goals when goals.isNotEmpty)
            DaySection(section.part, goals),
      ],
      entries: [
        for (final entry in agenda.entries)
          if (!chosen.contains(entry.id)) entry,
      ],
    );
  }

  final List<TrackedGoal> rescue;
  final List<FirstThing> first;
  final List<DaySection> sections;
  final List<AgendaEntry> entries;

  /// Lo que no está elegido, en el orden en que se ve.
  List<FirstThing> get others => [
    for (final section in sections)
      for (final goal in section.goals) FirstGoal(goal),
    for (final entry in entries) FirstEntry(entry),
  ];

  static Iterable<FirstThing> _things(DayPlan plan, DayAgenda agenda) => [
    for (final section in plan.sections)
      for (final goal in section.goals) FirstGoal(goal),
    for (final entry in agenda.entries) FirstEntry(entry),
  ];

  @override
  List<Object?> get props => [rescue, first, sections, entries];
}
