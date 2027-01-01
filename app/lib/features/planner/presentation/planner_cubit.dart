import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/planner/domain/day_agenda.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';

sealed class PlannerState extends Equatable {
  const PlannerState();

  @override
  List<Object?> get props => [];
}

final class PlannerLoading extends PlannerState {
  const PlannerLoading();
}

final class PlannerError extends PlannerState {
  const PlannerError();
}

final class PlannerReady extends PlannerState {
  const PlannerReady(this.planner, this.today);

  final Planner planner;
  final LocalDate today;

  DayAgenda agendaOn(LocalDate date) =>
      DayAgenda.of(planner, date, today: today);

  /// Nulo si se eliminó, quizá en otro teléfono.
  TrackedProject? project(String id) =>
      planner.projects.where((p) => p.project.id == id).firstOrNull;

  @override
  List<Object?> get props => [planner, today];
}

/// Lo planeado, para «Planes» y las pantallas de una meta grande.
class PlannerCubit extends Cubit<PlannerState> {
  PlannerCubit(this._planner) : super(const PlannerLoading()) {
    _changes = _planner.watch().listen(
      (planner) => emit(PlannerReady(planner, _planner.today)),
      onError: (Object _) => emit(const PlannerError()),
    );
  }

  final PlannerUseCases _planner;
  late final StreamSubscription<void> _changes;

  Future<Result<Project, PlannerFailure>> create(
    ProjectDraft draft,
    List<StepDraft> steps,
  ) => _planner.createProject(draft, [for (final step in steps) step.text]);

  Future<PlannerResult> revise(
    String id,
    ProjectDraft draft,
    List<StepDraft> steps,
    Set<String> removed,
  ) => _with(
    id,
    (tracked) =>
        _planner.reviseProject(tracked, draft, steps, removed: removed),
  );

  Future<PlannerResult> changeDueOn(Project project, LocalDate? date) =>
      _planner.editProject(project, ProjectDraft.of(project).withDueOn(date));

  Future<PlannerResult> removeProject(Project project) =>
      _planner.removeProject(project);

  Future<PlannerResult> finish(TrackedProject tracked) =>
      _planner.finish(tracked);

  Future<PlannerResult> addStep(String id, String text, LocalDate? day) =>
      _with(id, (tracked) => _planner.addStep(tracked, text, plannedOn: day));

  Future<PlannerResult> editStep(
    ProjectStep step,
    String text,
    LocalDate? day,
  ) => _planner.editStep(step, text, plannedOn: day);

  Future<PlannerResult> markStep(ProjectStep step, {required bool done}) =>
      _with(
        step.projectId,
        (tracked) => _planner.markStep(tracked, step, done: done),
      );

  Future<PlannerResult> removeStep(ProjectStep step) =>
      _with(step.projectId, (tracked) => _planner.removeStep(tracked, step));

  Future<PlannerResult> addTask(String text, LocalDate? day) =>
      _planner.addTask(text, plannedOn: day);

  Future<PlannerResult> editTask(Task task, String text, LocalDate? day) =>
      _planner.editTask(task, text, plannedOn: day);

  Future<PlannerResult> removeTask(Task task) => _planner.removeTask(task);

  Future<PlannerResult> mark(AgendaEntry entry, {required bool done}) =>
      switch (entry) {
        TaskEntry(:final task) => _planner.markTask(task, done: done),
        StepEntry(:final step) => markStep(step, done: done),
      };

  /// Sin [date], crea una.
  Future<PlannerResult> saveDate(SpecialDate? date, DateDraft draft) =>
      date == null ? _planner.addDate(draft) : _planner.editDate(date, draft);

  Future<PlannerResult> removeDate(SpecialDate date) =>
      _planner.removeDate(date);

  LocalDate? nextReminder(
    DateDraft draft, {
    required int hour,
    required int minute,
  }) => _planner.nextReminder(draft, hour: hour, minute: minute);

  /// Con la pantalla abierta pudo cambiar el día.
  void refresh() {
    if (state case PlannerReady(:final planner)) {
      emit(PlannerReady(planner, _planner.today));
    }
  }

  /// Con la meta grande como está ahora, no como estaba al abrir la pantalla.
  Future<PlannerResult> _with(
    String id,
    Future<PlannerResult> Function(TrackedProject) change,
  ) async => switch (state) {
    final PlannerReady ready => switch (ready.project(id)) {
      final tracked? => await change(tracked),
      null => const Err(PlannerFailure.storage),
    },
    PlannerLoading() || PlannerError() => const Err(PlannerFailure.storage),
  };

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
