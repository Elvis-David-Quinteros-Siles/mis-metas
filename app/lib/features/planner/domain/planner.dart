import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

/// Algo que no es una meta diaria: se guarda y se envía por separado.
sealed class PlannerItem extends Equatable {
  const PlannerItem();

  /// Distingue uno de otro: su id, o la fecha en lo elegido para un día.
  Object get key;

  /// Los textos no deben llegar a un registro (RNF-15).
  @override
  bool get stringify => false;
}

/// Meta grande: algo con final, dividido en pasos (RF-30).
final class Project extends PlannerItem {
  const Project({
    required this.id,
    required this.name,
    this.why,
    this.areaId,
    this.dueOn,
    this.finishedOn,
  });

  final String id;
  final String name;
  final String? why;
  final String? areaId;
  final LocalDate? dueOn;

  /// Nulo mientras está en marcha.
  final LocalDate? finishedOn;

  static const maxName = 120;
  static const maxWhy = 300;

  /// Los que se pueden tener a la vez (RF-30.1).
  static const maxSteps = 30;

  bool get isFinished => finishedOn != null;

  /// Pasó la fecha final: se ofrece cambiarla o quitarla (RF-30.4).
  bool needsNewDate(LocalDate today) =>
      !isFinished && dueOn != null && dueOn! < today;

  Project finished(LocalDate on) => _withFinishedOn(on);

  Project reopened() => _withFinishedOn(null);

  Project _withFinishedOn(LocalDate? on) => Project(
    id: id,
    name: name,
    why: why,
    areaId: areaId,
    dueOn: dueOn,
    finishedOn: on,
  );

  @override
  Object get key => id;

  @override
  List<Object?> get props => [id, name, why, areaId, dueOn, finishedOn];
}

/// Parte de una meta grande que se hace una vez.
final class ProjectStep extends PlannerItem {
  const ProjectStep({
    required this.id,
    required this.projectId,
    required this.text,
    required this.position,
    this.plannedOn,
    this.doneOn,
  });

  final String id;
  final String projectId;
  final String text;

  /// Con espacio entre uno y otro, para mover un solo paso (S-134).
  final int position;
  final LocalDate? plannedOn;
  final LocalDate? doneOn;

  static const maxText = 120;

  bool get isDone => doneOn != null;

  ProjectStep marked(LocalDate? on) => ProjectStep(
    id: id,
    projectId: projectId,
    text: text,
    position: position,
    plannedOn: plannedOn,
    doneOn: on,
  );

  ProjectStep renamed(String text) => ProjectStep(
    id: id,
    projectId: projectId,
    text: text,
    position: position,
    plannedOn: plannedOn,
    doneOn: doneOn,
  );

  ProjectStep movedTo(int position) => ProjectStep(
    id: id,
    projectId: projectId,
    text: text,
    position: position,
    plannedOn: plannedOn,
    doneOn: doneOn,
  );

  @override
  Object get key => id;

  @override
  List<Object?> get props => [id, projectId, text, position, plannedOn, doneOn];
}

/// Algo por hacer una sola vez (RF-31.1).
final class Task extends PlannerItem {
  const Task({
    required this.id,
    required this.text,
    this.plannedOn,
    this.doneOn,
  });

  final String id;
  final String text;

  /// Nulo: «Algún día».
  final LocalDate? plannedOn;
  final LocalDate? doneOn;

  static const maxText = 120;

  bool get isDone => doneOn != null;

  Task marked(LocalDate? on) =>
      Task(id: id, text: text, plannedOn: plannedOn, doneOn: on);

  @override
  Object get key => id;

  @override
  List<Object?> get props => [id, text, plannedOn, doneOn];
}

/// Día para recordar, una vez o cada año (RF-31.4).
final class SpecialDate extends PlannerItem {
  const SpecialDate({
    required this.id,
    required this.name,
    required this.date,
    required this.yearly,
    this.remindBefore,
  });

  final String id;
  final String name;

  /// La primera vez, si se repite.
  final LocalDate date;
  final bool yearly;

  /// Uno de [reminders], o nulo sin recuerdo.
  final int? remindBefore;

  static const maxName = 60;
  static const reminders = [0, 1, 7];

  bool isOn(LocalDate day) => day >= date && _inYear(day.year) == day;

  /// La próxima vez, contando [from]. Nulo si ya no vuelve.
  LocalDate? nextFrom(LocalDate from) {
    if (from <= date) return date;
    if (!yearly) return null;
    final thisYear = _inYear(from.year);
    return thisYear >= from ? thisYear : _inYear(from.year + 1);
  }

  /// El próximo día en que toca recordarla, contando [from] (RF-31.5).
  LocalDate? nextReminder(LocalDate from) {
    final before = remindBefore;
    if (before == null) return null;
    return nextFrom(from.addDays(before))?.addDays(-before);
  }

  LocalDate _inYear(int year) {
    if (!yearly) return date;
    final day = LocalDate(year, date.month, date.day);
    // El 29 de febrero de un año no bisiesto sería 1 de marzo (S-112).
    return day.month == date.month ? day : day.addDays(-1);
  }

  @override
  Object get key => id;

  @override
  List<Object?> get props => [id, name, date, yearly, remindBefore];
}

/// Las metas o tareas que van primero en una fecha (RF-31.7).
final class DayFocus extends PlannerItem {
  const DayFocus(this.date, this.itemIds);

  final LocalDate date;

  /// En orden. Un id que ya no existe se ignora al mostrar.
  final List<String> itemIds;

  static const maxItems = 3;

  @override
  Object get key => date;

  @override
  List<Object?> get props => [date, itemIds];
}

/// Una meta grande con sus pasos, en orden.
final class TrackedProject extends Equatable {
  const TrackedProject(this.project, this.steps);

  final Project project;
  final List<ProjectStep> steps;

  int get done => steps.where((s) => s.isDone).length;

  /// El que sigue. Nulo si no falta ninguno.
  ProjectStep? get next => steps.where((s) => !s.isDone).firstOrNull;

  /// Todo hecho: falta que la persona diga si está terminada (RF-30.5).
  bool get isReady => !project.isFinished && steps.isNotEmpty && next == null;

  @override
  List<Object?> get props => [project, steps];

  @override
  bool get stringify => false;
}

/// Todo lo planeado, en orden de creación.
final class Planner extends Equatable {
  const Planner({
    this.projects = const [],
    this.tasks = const [],
    this.dates = const [],
    this.focus = const {},
  });

  factory Planner.of(Iterable<PlannerItem> items) {
    final projects = <Project>[];
    final steps = <String, List<ProjectStep>>{};
    final tasks = <Task>[];
    final dates = <SpecialDate>[];
    final focus = <LocalDate, List<String>>{};
    for (final item in items) {
      switch (item) {
        case Project():
          projects.add(item);
        case ProjectStep():
          (steps[item.projectId] ??= []).add(item);
        case Task():
          tasks.add(item);
        case SpecialDate():
          dates.add(item);
        case DayFocus():
          focus[item.date] = item.itemIds;
      }
    }
    return Planner(
      projects: [
        for (final project in projects)
          TrackedProject(
            project,
            (steps[project.id] ?? [])..sort(
              (a, b) => a.position != b.position
                  ? a.position.compareTo(b.position)
                  : a.id.compareTo(b.id),
            ),
          ),
      ],
      tasks: tasks,
      dates: dates,
      focus: focus,
    );
  }

  final List<TrackedProject> projects;
  final List<Task> tasks;
  final List<SpecialDate> dates;
  final Map<LocalDate, List<String>> focus;

  List<String> focusOn(LocalDate date) => focus[date] ?? const [];

  @override
  List<Object?> get props => [projects, tasks, dates, focus];

  @override
  bool get stringify => false;
}
