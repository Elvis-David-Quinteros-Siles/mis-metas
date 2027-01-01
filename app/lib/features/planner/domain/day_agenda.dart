import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/planner/domain/planner.dart';

/// Una tarea o un paso que se ve en una fecha.
sealed class AgendaEntry extends Equatable {
  const AgendaEntry();

  String get id;
  String get text;
  LocalDate? get plannedOn;
  LocalDate? get doneOn;

  bool get isDone => doneOn != null;

  @override
  bool get stringify => false;
}

final class TaskEntry extends AgendaEntry {
  const TaskEntry(this.task);

  final Task task;

  @override
  String get id => task.id;
  @override
  String get text => task.text;
  @override
  LocalDate? get plannedOn => task.plannedOn;
  @override
  LocalDate? get doneOn => task.doneOn;

  @override
  List<Object?> get props => [task];
}

final class StepEntry extends AgendaEntry {
  const StepEntry(this.project, this.step);

  final Project project;
  final ProjectStep step;

  @override
  String get id => step.id;
  @override
  String get text => step.text;
  @override
  LocalDate? get plannedOn => step.plannedOn;
  @override
  LocalDate? get doneOn => step.doneOn;

  @override
  List<Object?> get props => [project, step];
}

/// Lo que Hoy agrega a las metas, solo si existe (RNF-16).
final class DayAgenda extends Equatable {
  const DayAgenda({this.entries = const [], this.dates = const []});

  factory DayAgenda.of(
    Planner planner,
    LocalDate date, {
    required LocalDate today,
  }) {
    bool isSeen(AgendaEntry entry) {
      final planned = entry.plannedOn;
      if (planned == null || planned > date) return false;
      // Lo que falta pasa al día siguiente (RF-31.3); lo hecho se queda en el
      // día en que se hizo (S-132).
      return entry.isDone ? entry.doneOn == date : date >= today;
    }

    return DayAgenda(
      entries:
          [
            for (final task in planner.tasks) TaskEntry(task),
            for (final TrackedProject(:project, :steps) in planner.projects)
              for (final step in steps)
                if (step.isDone || !project.isFinished)
                  StepEntry(project, step),
          ].where(isSeen).toList()..sort(
            (a, b) => a.plannedOn != b.plannedOn
                ? a.plannedOn!.compareTo(b.plannedOn!)
                : a.id.compareTo(b.id),
          ),
      dates: [
        for (final special in planner.dates)
          if (special.isOn(date)) special,
      ],
    );
  }

  /// Primero lo que se planeó antes.
  final List<AgendaEntry> entries;
  final List<SpecialDate> dates;

  bool get isEmpty => entries.isEmpty && dates.isEmpty;

  @override
  List<Object?> get props => [entries, dates];
}
