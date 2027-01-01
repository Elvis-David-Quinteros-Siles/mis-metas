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

/// Un paso mientras se escribe. Sin [id], es nuevo.
final class StepDraft {
  const StepDraft(this.text, {this.id});

  final String text;
  final String? id;

  StepDraft withText(String text) => StepDraft(text, id: id);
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

  /// Un paso nuevo, que todavía no tiene sitio.
  static const _unplaced = -1 << 52;

  LocalDate get today => LocalDate.of(_now());

  Stream<Planner> watch() => _repository.watch();

  /// Las líneas vacías de [steps] no cuentan.
  Future<Result<Project, PlannerFailure>> createProject(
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
    final saved = await _repository.save([
      project,
      for (final (index, text) in texts.indexed)
        ProjectStep(
          id: _newId(),
          projectId: project.id,
          text: text,
          position: (index + 1) * _gap,
        ),
    ]);
    return switch (saved) {
      Ok() => Ok(project),
      Err(:final failure) => Err(failure),
    };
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
      ? _repository.save([tracked.project.finished(today)])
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
  }) => _saveStep(tracked, step.marked(done ? today : null));

  Future<PlannerResult> removeStep(
    TrackedProject tracked,
    ProjectStep step,
  ) async => tracked.steps.length <= 1
      ? const Err(PlannerFailure.stepRequired)
      : _repository.remove(step);

  /// Guarda juntos los datos y los pasos, en el orden de [steps]. Solo se quitan
  /// los de [removed]: otro teléfono pudo agregar alguno mientras tanto.
  Future<PlannerResult> reviseProject(
    TrackedProject tracked,
    ProjectDraft draft,
    List<StepDraft> steps, {
    required Set<String> removed,
  }) async {
    final current = {
      for (final step in tracked.steps)
        if (!removed.contains(step.id)) step.id: step,
    };
    final seen = {for (final step in steps) step.id};
    final isEmptied = steps.any((s) => s.id != null && s.text.trim().isEmpty);
    final wanted = [
      for (final step in steps)
        ?switch ((step.id, step.text.trim())) {
          (final id?, final text) => current[id]?.renamed(text),
          (null, '') => null,
          (null, final text) => ProjectStep(
            id: _newId(),
            projectId: tracked.project.id,
            text: text,
            position: _unplaced,
          ),
        },
      for (final step in current.values)
        if (!seen.contains(step.id)) step,
    ];
    final added = wanted.where((s) => s.position == _unplaced).length;
    final failure =
        _check(draft) ??
        (wanted.isEmpty || isEmptied ? PlannerFailure.stepRequired : null) ??
        (added > 0 && wanted.length > Project.maxSteps
            ? PlannerFailure.tooManySteps
            : null) ??
        wanted
            .map((s) => _checkText(s.text, ProjectStep.maxText))
            .nonNulls
            .firstOrNull;
    if (failure != null) return Err(failure);
    final project = _project(
      tracked.project.id,
      draft,
      finishedOn: added > 0 ? null : tracked.project.finishedOn,
    );
    final changes = <PlannerItem>[
      if (project != tracked.project) project,
      for (final step in _placed(wanted))
        if (step != current[step.id]) step,
    ];
    final gone = [
      for (final step in tracked.steps)
        if (removed.contains(step.id)) step,
    ];
    return changes.isEmpty && gone.isEmpty
        ? const Ok(null)
        : _repository.save(changes, removed: gone);
  }

  /// Da a cada paso una posición que respeta el orden de [steps], y cambia las
  /// menos posibles (S-134).
  static List<ProjectStep> _placed(List<ProjectStep> steps) {
    final kept = _longestInOrder(steps);
    final placed = <ProjectStep>[];
    for (var i = 0; i < steps.length;) {
      if (kept.contains(i)) {
        placed.add(steps[i++]);
        continue;
      }
      var end = i;
      while (end < steps.length && !kept.contains(end)) {
        end++;
      }
      final count = end - i;
      final before = i == 0 ? null : placed.last.position;
      final after = end == steps.length ? null : steps[end].position;
      // No queda espacio: se vuelven a repartir todos.
      if (before != null && after != null && after - before <= count) {
        return [
          for (final (index, step) in steps.indexed)
            step.movedTo((index + 1) * _gap),
        ];
      }
      for (var k = 0; k < count; k++) {
        placed.add(
          steps[i + k].movedTo(
            before == null
                ? after == null
                      ? (k + 1) * _gap
                      : after - (count - k) * _gap
                : after == null
                ? before + (k + 1) * _gap
                : before + (after - before) * (k + 1) ~/ (count + 1),
          ),
        );
      }
      i = end;
    }
    return placed;
  }

  /// Los lugares de la serie más larga que ya está en orden.
  static Set<int> _longestInOrder(List<ProjectStep> steps) {
    final best = <List<int>>[];
    var longest = const <int>[];
    for (final (i, step) in steps.indexed) {
      var own = const <int>[];
      if (step.position != _unplaced) {
        for (var j = 0; j < i; j++) {
          if (steps[j].position < step.position &&
              best[j].length > own.length) {
            own = best[j];
          }
        }
        own = [...own, i];
      }
      best.add(own);
      if (own.length > longest.length) longest = own;
    }
    return longest.toSet();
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
      _repository.save([task.marked(done ? today : null)]);

  Future<PlannerResult> removeTask(Task task) => _repository.remove(task);

  Future<PlannerResult> addDate(DateDraft draft) => _saveDate(_newId(), draft);

  Future<PlannerResult> editDate(SpecialDate date, DateDraft draft) =>
      _saveDate(date.id, draft);

  /// El próximo día en que llegaría el recuerdo de [draft], con el aviso de las
  /// [hour]:[minute]. Nulo si no tiene o ya no llega a tiempo.
  LocalDate? nextReminder(
    DateDraft draft, {
    required int hour,
    required int minute,
  }) {
    final now = _now();
    final isLate = now.hour * 60 + now.minute >= hour * 60 + minute;
    return _date('', draft).nextReminder(isLate ? today.addDays(1) : today);
  }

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
    return _repository.save([_date(id, draft)]);
  }

  static SpecialDate _date(String id, DateDraft draft) => SpecialDate(
    id: id,
    name: draft.name.trim(),
    date: draft.date,
    yearly: draft.yearly,
    remindBefore: draft.remindBefore,
  );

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
