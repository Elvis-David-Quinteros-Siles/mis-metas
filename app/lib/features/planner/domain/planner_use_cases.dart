import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';

typedef PlannerResult = Result<void, PlannerFailure>;

/// Lo que se escribe de una meta grande.
final class ProjectDraft {
  const ProjectDraft({required this.name, this.why, this.areaId, this.dueOn});

  ProjectDraft.of(Project project)
    : name = project.name,
      why = project.why,
      areaId = project.areaId,
      dueOn = project.dueOn;

  final String name;
  final String? why;
  final String? areaId;
  final LocalDate? dueOn;

  ProjectDraft withDueOn(LocalDate? date) =>
      ProjectDraft(name: name, why: why, areaId: areaId, dueOn: date);
}

/// Lo que se escribe de una fecha especial.
final class DateDraft {
  const DateDraft({
    required this.name,
    required this.date,
    required this.yearly,
    this.remindBefore,
  });

  final String name;
  final LocalDate date;
  final bool yearly;
  final int? remindBefore;
}

class PlannerUseCases {
  const PlannerUseCases(this._repository, this._newId, this._now);

  final PlannerRepository _repository;
  final String Function() _newId;
  final DateTime Function() _now;

  /// Espacio entre dos pasos (S-134).
  static const _gap = 1024;

  LocalDate get _today => LocalDate.of(_now());

  Stream<Planner> watch() => _repository.watch();

  /// Las líneas vacías de [steps] no cuentan.
  Future<PlannerResult> createProject(
    ProjectDraft draft,
    List<String> steps,
  ) async {
    final texts = [
      for (final step in steps)
        if (step.trim() case final text when text.isNotEmpty) text,
    ];
    final failure =
        _check(draft) ??
        (texts.isEmpty ? PlannerFailure.stepRequired : null) ??
        (texts.length > Project.maxSteps
            ? PlannerFailure.tooManySteps
            : null) ??
        texts
            .map((t) => _checkText(t, ProjectStep.maxText))
            .nonNulls
            .firstOrNull;
    if (failure != null) return Err(failure);
    final project = _project(_newId(), draft);
    return _repository.save([
      project,
      for (final (index, text) in texts.indexed)
        ProjectStep(
          id: _newId(),
          projectId: project.id,
          text: text,
          position: (index + 1) * _gap,
        ),
    ]);
  }

  Future<PlannerResult> editProject(Project project, ProjectDraft draft) async {
    if (_check(draft) case final failure?) return Err(failure);
    return _repository.save([
      _project(project.id, draft, finishedOn: project.finishedOn),
    ]);
  }

  Future<PlannerResult> removeProject(Project project) =>
      _repository.remove(project);

  /// La persona dice que está terminada (RF-30.5).
  Future<PlannerResult> finish(TrackedProject tracked) async => tracked.isReady
      ? _repository.save([tracked.project.finished(_today)])
      : const Err(PlannerFailure.stepsLeft);

  Future<PlannerResult> addStep(
    TrackedProject tracked,
    String text, {
    LocalDate? plannedOn,
  }) async {
    final clean = text.trim();
    if (_checkText(clean, ProjectStep.maxText) case final failure?) {
      return Err(failure);
    }
    // Otro teléfono puede haber dejado más (S-122).
    if (tracked.steps.length >= Project.maxSteps) {
      return const Err(PlannerFailure.tooManySteps);
    }
    return _saveStep(
      tracked,
      ProjectStep(
        id: _newId(),
        projectId: tracked.project.id,
        text: clean,
        position: (tracked.steps.lastOrNull?.position ?? 0) + _gap,
        plannedOn: plannedOn,
      ),
    );
  }

  Future<PlannerResult> editStep(
    ProjectStep step,
    String text, {
    LocalDate? plannedOn,
  }) async {
    final clean = text.trim();
    if (_checkText(clean, ProjectStep.maxText) case final failure?) {
      return Err(failure);
    }
    return _repository.save([
      ProjectStep(
        id: step.id,
        projectId: step.projectId,
        text: clean,
        position: step.position,
        plannedOn: plannedOn,
        doneOn: step.doneOn,
      ),
    ]);
  }

  Future<PlannerResult> markStep(
    TrackedProject tracked,
    ProjectStep step, {
    required bool done,
  }) => _saveStep(tracked, step.marked(done ? _today : null));

  Future<PlannerResult> removeStep(
    TrackedProject tracked,
    ProjectStep step,
  ) async => tracked.steps.length <= 1
      ? const Err(PlannerFailure.stepRequired)
      : _repository.remove(step);

  /// Lleva el paso del lugar [from] al lugar [to], contando desde 0.
  Future<PlannerResult> moveStep(
    TrackedProject tracked,
    int from,
    int to,
  ) async {
    if (from == to) return const Ok(null);
    final steps = [...tracked.steps];
    final moved = steps.removeAt(from);
    final before = to == 0 ? null : steps[to - 1].position;
    final after = to == steps.length ? null : steps[to].position;
    steps.insert(to, moved);
    final position = before == null
        ? after! - _gap
        : after == null
        ? before + _gap
        : before + (after - before) ~/ 2;
    if (position != before && position != after) {
      return _repository.save([moved.movedTo(position)]);
    }
    // No queda espacio: se vuelven a repartir todos.
    return _repository.save([
      for (final (index, step) in steps.indexed)
        step.movedTo((index + 1) * _gap),
    ]);
  }

  Future<PlannerResult> addTask(String text, {LocalDate? plannedOn}) =>
      _saveTask(Task(id: _newId(), text: text.trim(), plannedOn: plannedOn));

  Future<PlannerResult> editTask(
    Task task,
    String text, {
    LocalDate? plannedOn,
  }) => _saveTask(
    Task(
      id: task.id,
      text: text.trim(),
      plannedOn: plannedOn,
      doneOn: task.doneOn,
    ),
  );

  Future<PlannerResult> markTask(Task task, {required bool done}) =>
      _repository.save([task.marked(done ? _today : null)]);

  Future<PlannerResult> removeTask(Task task) => _repository.remove(task);

  Future<PlannerResult> addDate(DateDraft draft) => _saveDate(_newId(), draft);

  Future<PlannerResult> editDate(SpecialDate date, DateDraft draft) =>
      _saveDate(date.id, draft);

  Future<PlannerResult> removeDate(SpecialDate date) =>
      _repository.remove(date);

  /// Lo que va primero ese día, en lugar de lo que hubiera (RF-31.6).
  Future<PlannerResult> choose(LocalDate date, Iterable<String> ids) async {
    final chosen = {...ids}.toList();
    return chosen.length > DayFocus.maxItems
        ? const Err(PlannerFailure.tooManyChosen)
        : _repository.save([DayFocus(date, chosen)]);
  }

  /// Un paso por hacer vuelve a poner en marcha su meta grande (S-133).
  Future<PlannerResult> _saveStep(TrackedProject tracked, ProjectStep step) =>
      _repository.save([
        if (tracked.project.isFinished && !step.isDone)
          tracked.project.reopened(),
        step,
      ]);

  Future<PlannerResult> _saveTask(Task task) async {
    final failure = _checkText(task.text, Task.maxText);
    return failure == null ? _repository.save([task]) : Err(failure);
  }

  Future<PlannerResult> _saveDate(String id, DateDraft draft) async {
    final name = draft.name.trim();
    if (_checkText(name, SpecialDate.maxName) case final failure?) {
      return Err(failure);
    }
    return _repository.save([
      SpecialDate(
        id: id,
        name: name,
        date: draft.date,
        yearly: draft.yearly,
        remindBefore: draft.remindBefore,
      ),
    ]);
  }

  static Project _project(
    String id,
    ProjectDraft draft, {
    LocalDate? finishedOn,
  }) {
    final why = draft.why?.trim();
    return Project(
      id: id,
      name: draft.name.trim(),
      why: why == null || why.isEmpty ? null : why,
      areaId: draft.areaId,
      dueOn: draft.dueOn,
      finishedOn: finishedOn,
    );
  }

  static PlannerFailure? _check(ProjectDraft draft) =>
      _checkText(draft.name.trim(), Project.maxName) ??
      ((draft.why?.trim().runes.length ?? 0) > Project.maxWhy
          ? PlannerFailure.whyTooLong
          : null);

  static PlannerFailure? _checkText(String text, int max) => text.isEmpty
      ? PlannerFailure.textRequired
      : text.runes.length > max
      ? PlannerFailure.textTooLong
      : null;
}
