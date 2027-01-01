import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';
import 'package:mismetas/features/journal/domain/win.dart';
import 'package:mismetas/features/month/domain/year_summary.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';

sealed class YearState extends Equatable {
  const YearState();

  @override
  List<Object?> get props => [];

  @override
  bool get stringify => false;
}

final class YearLoading extends YearState {
  const YearLoading();
}

final class YearError extends YearState {
  const YearError();
}

final class YearReady extends YearState {
  const YearReady(this.summary);

  final YearSummary summary;

  @override
  List<Object?> get props => [summary];
}

/// El resumen de un año (RF-34.5).
class YearCubit extends Cubit<YearState> {
  YearCubit(
    this._goals,
    JournalUseCases journal,
    PlannerUseCases planner,
    this.year,
  ) : super(const YearLoading()) {
    _changes = [
      _goals.watchGoals().listen((goals) {
        _latest = goals;
        _show();
      }, onError: _fail),
      journal.watch().listen((journal) {
        _wins = journal.wins;
        _show();
      }, onError: _fail),
      planner.watch().listen((plans) {
        _projects = [for (final tracked in plans.projects) tracked.project];
        _show();
      }, onError: _fail),
    ];
  }

  final GoalUseCases _goals;
  final int year;
  late final List<StreamSubscription<void>> _changes;
  List<TrackedGoal>? _latest;
  List<Win>? _wins;
  List<Project>? _projects;

  bool get isOver => isYearOver(year, _goals.today);

  void _show() {
    final (goals, wins, projects) = (_latest, _wins, _projects);
    if (goals == null || wins == null || projects == null) return;
    emit(
      YearReady(
        YearSummary.of(goals, wins, projects, year, today: _goals.today),
      ),
    );
  }

  void _fail(Object _) => emit(const YearError());

  @override
  Future<void> close() async {
    for (final change in _changes) {
      await change.cancel();
    }
    return super.close();
  }
}
