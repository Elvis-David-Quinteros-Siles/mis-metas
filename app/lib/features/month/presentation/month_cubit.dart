import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/area_use_cases.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/domain/month_review.dart';
import 'package:mismetas/features/month/domain/year_summary.dart';

sealed class MonthState extends Equatable {
  const MonthState();

  @override
  List<Object?> get props => [];
}

final class MonthLoading extends MonthState {
  const MonthLoading();
}

/// Todavía no hay metas.
final class MonthEmpty extends MonthState {
  const MonthEmpty();
}

final class MonthError extends MonthState {
  const MonthError();
}

final class MonthReady extends MonthState {
  const MonthReady({
    required this.summary,
    required this.focus,
    required this.canGoBack,
    required this.canGoForward,
    required this.year,
    required this.isYearOver,
    this.areas = const [],
    this.area,
    this.comparison,
    this.reviewable,
  });

  final MonthSummary summary;

  /// Las que usa alguna meta. Vacía si no hay nada que filtrar.
  final List<Area> areas;
  final Area? area;
  final MonthFocus focus;
  final bool canGoBack;
  final bool canGoForward;

  /// Junto al mes anterior (RF-33.3). Nula si entonces no había metas (S-143).
  final MonthComparison? comparison;

  /// El mes terminado que se puede revisar: el que se mira, o el anterior.
  final Month? reviewable;

  /// El año cuyo resumen se puede abrir (RF-34.6).
  final int year;
  final bool isYearOver;

  @override
  List<Object?> get props => [
    summary,
    focus,
    canGoBack,
    canGoForward,
    areas,
    area,
    comparison,
    reviewable,
    year,
    isYearOver,
  ];
}

/// Qué se mira de cerca.
sealed class MonthFocus extends Equatable {
  const MonthFocus();
}

final class DayFocus extends MonthFocus {
  const DayFocus(this.day);

  final int day;

  @override
  List<Object?> get props => [day];
}

/// Una meta, o todas si [goal] es nulo.
final class GoalFocus extends MonthFocus {
  const GoalFocus([this.goal]);

  final GoalMonth? goal;

  @override
  List<Object?> get props => [goal];
}

class MonthCubit extends Cubit<MonthState> {
  MonthCubit(this._goals, AreaUseCases areas) : super(const MonthLoading()) {
    _today = Month.of(_goals.today);
    _month = _today;
    _changes = _goals.watchGoals().listen((all) {
      _latest = all;
      _show();
    }, onError: (Object _) => emit(const MonthError()));
    _areaChanges = areas.watch().listen((areas) {
      _areas = areas;
      if (state is MonthReady) _show();
    }, onError: (Object _) => emit(const MonthError()));
  }

  final GoalUseCases _goals;
  late final StreamSubscription<List<TrackedGoal>> _changes;
  late final StreamSubscription<List<Area>> _areaChanges;
  List<TrackedGoal> _latest = const [];
  List<Area> _areas = const [];
  String? _areaId;
  late Month _today;
  late Month _month;

  /// Nulo si se mira por meta.
  int? _day;
  String? _goalId;

  /// La app volvió a primer plano: puede ser otro día, o el mes siguiente.
  void refresh() {
    if (state is! MonthReady && state is! MonthEmpty) return;
    final today = Month.of(_goals.today);
    if (_month == _today) _month = today;
    _today = today;
    _show();
  }

  void showPrevious() => _goTo(_month.previous);

  void showNext() => _goTo(_month.next);

  /// Nulo: todas.
  void showArea(String? id) {
    _areaId = id;
    _show();
  }

  void lookAtDays() {
    if (state case MonthReady(:final summary)) selectDay(summary.lastDay);
  }

  void lookAtGoals() {
    _day = null;
    _goalId = null;
    _show();
  }

  /// Los días que aún no llegan no se eligen.
  void selectDay(int day) {
    _day = day;
    _show();
  }

  /// Elegir otra vez la misma muestra todas.
  void selectGoal(String id) {
    _goalId = _day == null && _goalId == id ? null : id;
    _day = null;
    _show();
  }

  /// El día o la meta de al lado.
  void step(int by) {
    final MonthReady(:summary, :focus) = state as MonthReady;
    switch (focus) {
      case DayFocus(:final day):
        selectDay(day + by);
      case GoalFocus(:final goal):
        final goals = summary.goals;
        if (goals.isEmpty) return;
        final next = goal == null
            ? (by > 0 ? 0 : goals.length - 1)
            : (goals.indexOf(goal) + by) % goals.length;
        _goalId = goals[next].goal.id;
        _show();
    }
  }

  void _goTo(Month month) {
    _month = month;
    if (_day != null) _day = month.days;
    _show();
  }

  void _show() {
    if (_latest.isEmpty) return emit(const MonthEmpty());
    final first = MonthSummary.firstMonth(_latest);
    if (_month < first) _month = first;
    final used = {for (final g in _latest) g.goal.details.areaId};
    final areas = [
      for (final area in _areas)
        if (used.contains(area.id)) area,
    ];
    final area = areas.where((a) => a.id == _areaId).firstOrNull;
    final where = area == null
        ? null
        : (Goal goal) => goal.details.areaId == area.id;
    final summary = MonthSummary.of(
      _latest,
      _month,
      today: _goals.today,
      where: where,
    );
    final year = yearOfMonth(_month, first: first, today: _goals.today);
    final finished = _month < _today ? _month : _month.previous;
    emit(
      MonthReady(
        summary: summary,
        focus: switch (_day) {
          final day? => DayFocus(day.clamp(1, summary.lastDay)),
          null => GoalFocus(
            summary.goals.where((g) => g.goal.id == _goalId).firstOrNull,
          ),
        },
        canGoBack: first < _month,
        canGoForward: _month < _today,
        year: year,
        isYearOver: isYearOver(year, _goals.today),
        areas: areas,
        area: area,
        comparison: MonthComparison.of(
          _latest,
          _month,
          today: _goals.today,
          where: where,
        ),
        reviewable: finished < first ? null : finished,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    await _areaChanges.cancel();
    return super.close();
  }
}
