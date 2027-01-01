import 'dart:async';

import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goals_repository.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

/// Metas en memoria.
class FakeGoalsRepository implements GoalsRepository {
  FakeGoalsRepository([List<TrackedGoal> goals = const []])
    : goals = [...goals];

  final List<TrackedGoal> goals;
  GoalFailure? nextFailure;
  final _changes = StreamController<void>.broadcast(sync: true);

  Stream<T> _watch<T>(T Function() read) => Stream.multi((listener) {
    listener.add(read());
    final changes = _changes.stream.listen((_) => listener.add(read()));
    // Sin devolver el futuro: con el reloj simulado no terminaría.
    listener.onCancel = () => unawaited(changes.cancel());
  });

  @override
  Stream<List<TrackedGoal>> watchGoals() =>
      _watch(() => goals.where((g) => g.goal.deletedAt == null).toList());

  @override
  Stream<List<Goal>> watchDeleted() => _watch(
    () => [
      for (final g in goals)
        if (g.goal.deletedAt != null) g.goal,
    ],
  );

  @override
  Future<Result<void, GoalFailure>> create(Goal goal) async {
    if (nextFailure case final failure?) return Err(failure);
    goals.add(TrackedGoal(goal, const {}));
    _changes.add(null);
    return const Ok(null);
  }

  @override
  Future<Result<void, GoalFailure>> update(
    String id,
    GoalOperation operation,
    Goal Function(TrackedGoal current) change,
  ) => _replace(id, (g) => _with(g, goal: change(g)));

  @override
  Future<Result<void, GoalFailure>> record(
    String goalId,
    LocalDate date,
    DayRecord? Function(TrackedGoal current) change,
  ) => _replace(goalId, (g) {
    final record = change(g);
    if (record == null) return g;
    return _with(
      g,
      statuses: {...g.statuses, date: record.status},
      amounts: {
        ...g.amounts,
        if (record.amount > 0 || record.target != null)
          date: (amount: record.amount, target: record.target),
      },
      skipped: _toggled(g.skipped, date, on: record.skipped),
      reasons: {
        for (final entry in g.reasons.entries)
          if (entry.key != date) entry.key: entry.value,
        date: ?record.reason,
      },
    );
  });

  @override
  Future<Result<void, GoalFailure>> addAmount(
    String goalId,
    LocalDate date,
    DayAddition? Function(TrackedGoal current) change,
  ) => record(goalId, date, (current) => change(current)?.record);

  @override
  Future<Result<void, GoalFailure>> setRest(
    LocalDate date, {
    required bool resting,
  }) async {
    if (nextFailure case final failure?) return Err(failure);
    for (final (i, g) in goals.indexed) {
      goals[i] = _with(g, restDays: _toggled(g.restDays, date, on: resting));
    }
    _changes.add(null);
    return const Ok(null);
  }

  static Set<LocalDate> _toggled(
    Set<LocalDate> dates,
    LocalDate date, {
    required bool on,
  }) => on ? {...dates, date} : ({...dates}..remove(date));

  static TrackedGoal _with(
    TrackedGoal g, {
    Goal? goal,
    Map<LocalDate, CheckInStatus>? statuses,
    Map<LocalDate, DayAmount>? amounts,
    Set<LocalDate>? skipped,
    Set<LocalDate>? restDays,
    Map<LocalDate, DayReason>? reasons,
  }) => TrackedGoal(
    goal ?? g.goal,
    statuses ?? g.statuses,
    amounts: amounts ?? g.amounts,
    skipped: skipped ?? g.skipped,
    restDays: restDays ?? g.restDays,
    hours: g.hours,
    reasons: reasons ?? g.reasons,
  );

  Future<Result<void, GoalFailure>> _replace(
    String id,
    TrackedGoal Function(TrackedGoal) change,
  ) async {
    if (nextFailure case final failure?) return Err(failure);
    final index = goals.indexWhere((g) => g.goal.id == id);
    if (index < 0) return const Err(GoalFailure.notFound);
    goals[index] = change(goals[index]);
    _changes.add(null);
    return const Ok(null);
  }
}
