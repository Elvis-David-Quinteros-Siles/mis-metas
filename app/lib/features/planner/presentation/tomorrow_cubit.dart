import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/planner/domain/day_agenda.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';
import 'package:mismetas/features/today/domain/day_view.dart';

sealed class TomorrowState extends Equatable {
  const TomorrowState();

  @override
  List<Object?> get props => [];
}

final class TomorrowLoading extends TomorrowState {
  const TomorrowLoading();
}

final class TomorrowError extends TomorrowState {
  const TomorrowError();
}

final class TomorrowReady extends TomorrowState {
  const TomorrowReady(this.today, this.chosen, this.others);

  final LocalDate today;

  /// Lo que va primero, en orden.
  final List<FirstThing> chosen;
  final List<FirstThing> others;

  LocalDate get date => today.addDays(1);

  bool get isFull => chosen.length >= DayFocus.maxItems;

  @override
  List<Object?> get props => [today, chosen, others];
}

/// «Preparar mañana» (RF-31.6). Cada toque se guarda.
class TomorrowCubit extends Cubit<TomorrowState> {
  TomorrowCubit(GoalUseCases goals, this._planner)
    : super(const TomorrowLoading()) {
    _goalChanges = goals.watchGoals().listen((goals) {
      _goals = goals;
      _show();
    }, onError: _fail);
    _planChanges = _planner.watch().listen((planner) {
      _plan = planner;
      _show();
    }, onError: _fail);
  }

  final PlannerUseCases _planner;
  late final StreamSubscription<void> _goalChanges;
  late final StreamSubscription<void> _planChanges;
  List<TrackedGoal>? _goals;
  Planner? _plan;

  Future<PlannerResult>? choose(FirstThing thing) => switch (state) {
    final TomorrowReady ready when !ready.isFull => _save(ready, [
      ...ready.chosen,
      thing,
    ]),
    _ => null,
  };

  Future<PlannerResult>? remove(FirstThing thing) => switch (state) {
    final TomorrowReady ready => _save(ready, [
      for (final other in ready.chosen)
        if (other.id != thing.id) other,
    ]),
    _ => null,
  };

  Future<PlannerResult> _save(TomorrowReady ready, List<FirstThing> chosen) =>
      _planner.choose(ready.date, [for (final thing in chosen) thing.id]);

  void _show() {
    final (goals, plan) = (_goals, _plan);
    if (goals == null || plan == null) return;
    final today = _planner.today;
    final date = today.addDays(1);
    final view = DayView.of(
      DayPlan.of(goals, date, today: today),
      DayAgenda.of(plan, date, today: today),
      focus: plan.focusOn(date),
    );
    emit(TomorrowReady(today, view.first, view.others));
  }

  void _fail(Object _) => emit(const TomorrowError());

  @override
  Future<void> close() async {
    await _goalChanges.cancel();
    await _planChanges.cancel();
    return super.close();
  }
}
