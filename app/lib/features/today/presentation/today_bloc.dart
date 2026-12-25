import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';

sealed class TodayEvent {
  const TodayEvent();
}

final class TodayStarted extends TodayEvent {
  const TodayStarted();
}

/// La app volvió a primer plano: el día pudo cambiar.
final class TodayResumed extends TodayEvent {
  const TodayResumed();
}

final class DaySelected extends TodayEvent {
  const DaySelected(this.date);
  final LocalDate date;
}

final class GoalToggled extends TodayEvent {
  const GoalToggled(this.goalId);
  final String goalId;
}

final class GoalDeleted extends TodayEvent {
  const GoalDeleted(this.goalId);
  final String goalId;
}

/// «Deshacer» después de borrar.
final class GoalRestored extends TodayEvent {
  const GoalRestored(this.goalId);
  final String goalId;
}

final class _GoalsChanged extends TodayEvent {
  const _GoalsChanged(this.goals);
  final List<TrackedGoal> goals;
}

final class _GoalsFailed extends TodayEvent {
  const _GoalsFailed();
}

sealed class TodayState extends Equatable {
  const TodayState();

  @override
  List<Object?> get props => [];
}

final class TodayLoading extends TodayState {
  const TodayLoading();
}

/// Todavía no hay ninguna meta.
final class TodayEmpty extends TodayState {
  const TodayEmpty();
}

final class TodayError extends TodayState {
  const TodayError();
}

final class TodayReady extends TodayState {
  const TodayReady({
    required this.today,
    required this.plan,
    required this.week,
    this.failure,
  });

  final LocalDate today;

  /// El día elegido, que puede ser hoy.
  final DayPlan plan;
  final List<DayPlan> week;

  /// Un cambio que no se pudo guardar. Dura un solo estado.
  final GoalFailure? failure;

  bool get isToday => plan.date == today;

  @override
  List<Object?> get props => [today, plan, week, failure];
}

class TodayBloc extends Bloc<TodayEvent, TodayState> {
  TodayBloc(this._goals, this._now) : super(const TodayLoading()) {
    on<TodayStarted>((event, emit) async {
      _checkDay();
      await _changes?.cancel();
      _changes = _goals.watchGoals().listen(
        (goals) => add(_GoalsChanged(goals)),
        onError: (Object _) => add(const _GoalsFailed()),
      );
    });
    on<TodayResumed>((event, emit) {
      if (_checkDay()) _show(emit);
    });
    on<DaySelected>((event, emit) {
      final oldest = _today.addDays(-GoalUseCases.correctableDays);
      if (event.date > _today || event.date < oldest) return;
      _selected = event.date;
      _show(emit);
    });
    on<GoalToggled>(
      (event, emit) => _write(emit, _goals.toggle(event.goalId, _selected)),
    );
    on<GoalDeleted>((event, emit) => _write(emit, _goals.delete(event.goalId)));
    on<GoalRestored>(
      (event, emit) => _write(emit, _goals.restore(event.goalId)),
    );
    on<_GoalsChanged>((event, emit) {
      _latest = event.goals;
      _show(emit);
    });
    on<_GoalsFailed>((event, emit) => emit(const TodayError()));
  }

  final GoalUseCases _goals;
  final DateTime Function() _now;
  StreamSubscription<List<TrackedGoal>>? _changes;
  Timer? _midnight;
  List<TrackedGoal>? _latest;
  late LocalDate _today;
  late LocalDate _selected;
  bool _started = false;

  /// Pasa al día nuevo si cambió, y espera a la próxima medianoche (RF-04.6).
  bool _checkDay() {
    final now = _now();
    final today = LocalDate.of(now);
    final changed = !_started || today != _today;
    if (changed) {
      _started = true;
      _today = today;
      _selected = today;
    }
    _midnight?.cancel();
    _midnight = Timer(
      today.addDays(1).midnight.difference(now),
      () => add(const TodayResumed()),
    );
    return changed;
  }

  void _show(Emitter<TodayState> emit, {GoalFailure? failure}) {
    final goals = _latest;
    if (goals == null) return;
    emit(
      goals.isEmpty
          ? const TodayEmpty()
          : TodayReady(
              today: _today,
              plan: DayPlan.of(goals, _selected),
              week: weekOf(goals, _today),
              failure: failure,
            ),
    );
  }

  Future<void> _write(
    Emitter<TodayState> emit,
    Future<Result<void, GoalFailure>> change,
  ) async {
    if (await change case Err(:final failure)) {
      _show(emit, failure: failure);
      _show(emit);
    }
  }

  @override
  Future<void> close() async {
    _midnight?.cancel();
    await _changes?.cancel();
    return super.close();
  }
}
