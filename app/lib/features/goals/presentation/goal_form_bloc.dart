import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/photos.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/settings/domain/goal_limit.dart';

sealed class GoalFormEvent {
  const GoalFormEvent();
}

final class GoalFormStarted extends GoalFormEvent {
  const GoalFormStarted();
}

final class GoalDraftChanged extends GoalFormEvent {
  const GoalDraftChanged(this.change);
  final GoalDraft Function(GoalDraft draft) change;
}

final class GoalPhotoRequested extends GoalFormEvent {
  const GoalPhotoRequested(this.source);
  final PhotoSource source;
}

final class GoalSubmitted extends GoalFormEvent {
  const GoalSubmitted();
}

sealed class GoalFormState extends Equatable {
  const GoalFormState();

  @override
  List<Object?> get props => [];
}

final class GoalFormLoading extends GoalFormState {
  const GoalFormLoading();
}

final class GoalFormEditing extends GoalFormState {
  const GoalFormEditing(
    this.draft, {
    this.crowded = false,
    this.canBeImportant = true,
    this.saving = false,
    this.failure,
    this.startsOn,
  });

  final GoalDraft draft;

  /// Algún día elegido llega al límite elegido (RF-03.4, RF-26.6). Es una sugerencia.
  final bool crowded;

  /// Falso si otras 3 metas ya son importantes (RF-22.1).
  final bool canBeImportant;
  final bool saving;
  final GoalFailure? failure;

  /// Cuándo empieza el ritmo elegido, si no es hoy (RF-27.7).
  final LocalDate? startsOn;

  @override
  List<Object?> get props => [
    draft,
    crowded,
    canBeImportant,
    saving,
    failure,
    startsOn,
  ];
}

final class GoalFormSaved extends GoalFormState {
  const GoalFormSaved();
}

/// La meta que se iba a editar ya no está.
final class GoalFormGone extends GoalFormState {
  const GoalFormGone();
}

class GoalFormBloc extends Bloc<GoalFormEvent, GoalFormState> {
  /// Sin [_goalId], la meta es nueva y puede empezar con una propuesta.
  GoalFormBloc(
    this._goals,
    this._photos,
    this._goalId, {
    GoalDraft proposal = const GoalDraft(text: ''),
    this._limits,
  }) : super(const GoalFormLoading()) {
    on<GoalFormStarted>((event, emit) async {
      _limit = await _limits?.read() ?? GoalUseCases.manyGoals;
      final all = await _goals.watchGoals().first;
      _others = all.where((g) => g.goal.id != _goalId).toList();
      final current = all.where((g) => g.goal.id == _goalId).firstOrNull;
      if (_goalId != null && current == null) {
        emit(const GoalFormGone());
        return;
      }
      _current = current?.goal;
      emit(_editing(current == null ? proposal : GoalDraft.of(current.goal)));
    });
    on<GoalDraftChanged>((event, emit) {
      if (state case GoalFormEditing(:final draft, saving: false)) {
        emit(_editing(event.change(draft)));
      }
    });
    on<GoalPhotoRequested>((event, emit) async {
      final result = await _photos.pick(event.source);
      final current = state;
      if (current is! GoalFormEditing || current.saving) return;
      switch (result) {
        case Ok(value: null):
          break;
        case Ok(:final value):
          emit(_editing(current.draft.copyWith(photoId: () => value)));
        case Err():
          emit(
            GoalFormEditing(
              current.draft,
              crowded: current.crowded,
              startsOn: current.startsOn,
              canBeImportant: current.canBeImportant,
              failure: GoalFailure.photoUnusable,
            ),
          );
      }
    });
    on<GoalSubmitted>((event, emit) async {
      final current = state;
      if (current is! GoalFormEditing || current.saving) return;
      final draft = current.draft;
      emit(
        GoalFormEditing(
          draft,
          crowded: current.crowded,
          startsOn: current.startsOn,
          canBeImportant: current.canBeImportant,
          saving: true,
        ),
      );
      final result = _goalId == null
          ? await _goals.create(draft)
          : await _goals.edit(_goalId, draft);
      emit(switch (result) {
        Ok() => const GoalFormSaved(),
        Err(:final failure) => GoalFormEditing(
          draft,
          crowded: current.crowded,
          startsOn: current.startsOn,
          canBeImportant: current.canBeImportant,
          failure: failure,
        ),
      });
    });
  }

  final GoalUseCases _goals;
  final PhotoUseCases _photos;
  final String? _goalId;
  final GoalLimit? _limits;
  int _limit = GoalUseCases.manyGoals;
  List<TrackedGoal> _others = const [];
  Goal? _current;

  GoalFormEditing _editing(GoalDraft draft) => GoalFormEditing(
    draft,
    startsOn: _startsOn(draft.rhythm),
    crowded: _goals.isCrowded(draft.rhythm.days, _others, limit: _limit),
    canBeImportant: GoalUseCases.canBeImportant(_others),
  );

  LocalDate? _startsOn(Rhythm rhythm) {
    final current = _current;
    if (current == null || rhythm == current.plannedRhythm) return null;
    final date = current.startOf(rhythm, _goals.today);
    return date > _goals.today ? date : null;
  }
}
