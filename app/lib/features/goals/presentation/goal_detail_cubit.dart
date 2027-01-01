import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/month/domain/month.dart';

sealed class GoalDetailState extends Equatable {
  const GoalDetailState();

  @override
  List<Object?> get props => [];
}

final class GoalDetailLoading extends GoalDetailState {
  const GoalDetailLoading();
}

final class GoalDetailReady extends GoalDetailState {
  const GoalDetailReady(
    this.goal,
    this.today, {
    required this.history,
    required this.month,
    required this.canGoBack,
    required this.canGoForward,
  });

  final TrackedGoal goal;
  final LocalDate today;

  /// La de ahora, o la que empieza mañana.
  GoalPause? get pause => goal.goal.pauseAt(today);

  /// El mes que se mira (RF-17.4).
  final Month month;
  final GoalMonth history;
  final bool canGoBack;
  final bool canGoForward;

  @override
  List<Object?> get props => [
    goal,
    today,
    month,
    history,
    canGoBack,
    canGoForward,
  ];
}

final class GoalDetailGone extends GoalDetailState {
  const GoalDetailGone();
}

class GoalDetailCubit extends Cubit<GoalDetailState> {
  GoalDetailCubit(this._goals, this._id) : super(const GoalDetailLoading()) {
    _month = Month.of(_goals.today);
    _changes = _goals.watchGoals().listen((all) {
      _order = all.indexWhere((g) => g.goal.id == _id);
      _goal = _order < 0 ? null : all[_order];
      _show();
    }, onError: (Object _) => emit(const GoalDetailGone()));
  }

  final GoalUseCases _goals;
  final String _id;
  late final StreamSubscription<List<TrackedGoal>> _changes;
  late Month _month;
  TrackedGoal? _goal;
  int _order = 0;

  void showPreviousMonth() => _goTo(_month.previous);

  void showNextMonth() => _goTo(_month.next);

  void _goTo(Month month) {
    _month = month;
    _show();
  }

  void _show() {
    final goal = _goal;
    if (goal == null) return emit(const GoalDetailGone());
    final today = _goals.today;
    emit(
      GoalDetailReady(
        goal,
        today,
        month: _month,
        history: GoalMonth.of(goal, _order, _month, today),
        canGoBack: Month.of(goal.goal.createdOn) < _month,
        canGoForward: _month < Month.of(today),
      ),
    );
  }

  Future<Result<void, GoalFailure>> setSkipped({required bool skipped}) =>
      _goals.setSkipped(_id, _goals.today, skipped: skipped);

  /// El motivo de hoy (RF-32.4).
  Future<Result<void, GoalFailure>> setSkipReason(DayReason why) =>
      _goals.setSkipReason(_id, _goals.today, why.reason, text: why.text);

  Future<Result<void, GoalFailure>> fulfillToday() =>
      _goals.mark(_id, _goals.today, CheckInStatus.done);

  /// Baja un aumento (RF-29.4).
  Future<Result<void, GoalFailure>> lower() => _goals.lower(_id);

  Future<Result<void, GoalFailure>> pause(LocalDate? until) =>
      _goals.pause(_id, until: until);

  Future<Result<void, GoalFailure>> resume() => _goals.resume(_id);

  Future<Result<void, GoalFailure>> restart() => _goals.restart(_id);

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
