import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/area_use_cases.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_filter.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

sealed class GoalListState extends Equatable {
  const GoalListState();

  @override
  List<Object?> get props => [];
}

final class GoalListLoading extends GoalListState {
  const GoalListLoading();
}

final class GoalListError extends GoalListState {
  const GoalListError();
}

final class GoalListReady extends GoalListState {
  const GoalListReady({
    required this.goals,
    required this.areas,
    required this.filter,
    required this.today,
    required this.hasGoals,
  });

  /// Las que cumplen [filter].
  final List<Goal> goals;
  final List<Area> areas;
  final GoalFilter filter;
  final LocalDate today;

  /// Falso si la persona todavía no tiene ninguna.
  final bool hasGoals;

  Area? areaOf(Goal goal) =>
      areas.where((a) => a.id == goal.details.areaId).firstOrNull;

  @override
  List<Object?> get props => [goals, areas, filter, today, hasGoals];
}

/// «Mis metas». Los filtros viven aquí y no se guardan (S-105).
class GoalListCubit extends Cubit<GoalListState> {
  GoalListCubit(this._goalUseCases, AreaUseCases areas)
    : super(const GoalListLoading()) {
    _goalChanges = _goalUseCases.watchGoals().listen((goals) {
      _goals = [for (final g in goals) g.goal];
      _show();
    }, onError: _fail);
    _areaChanges = areas.watch().listen((areas) {
      _areas = areas;
      _show();
    }, onError: _fail);
  }

  final GoalUseCases _goalUseCases;
  late final StreamSubscription<void> _goalChanges;
  late final StreamSubscription<void> _areaChanges;
  List<Goal>? _goals;
  List<Area>? _areas;
  GoalFilter _filter = const GoalFilter();

  void filter(GoalFilter filter) {
    _filter = filter;
    _show();
  }

  void _show() {
    final (goals, areas) = (_goals, _areas);
    if (goals == null || areas == null) return;
    final ids = {for (final area in areas) area.id};
    // El área elegida se quitó en otro teléfono.
    if (_filter.areaId case final id?
        when id != GoalFilter.noArea && !ids.contains(id)) {
      _filter = _filter.copyWith(areaId: () => null);
    }
    final today = _goalUseCases.today;
    emit(
      GoalListReady(
        goals: _filter.apply(goals, areas: ids, today: today),
        areas: areas,
        filter: _filter,
        today: today,
        hasGoals: goals.isNotEmpty,
      ),
    );
  }

  void _fail(Object _) => emit(const GoalListError());

  @override
  Future<void> close() async {
    await _goalChanges.cancel();
    await _areaChanges.cancel();
    return super.close();
  }
}
