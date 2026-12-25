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
  ) => _replace(id, (g) => TrackedGoal(change(g), g.statuses));

  @override
  Future<Result<void, GoalFailure>> record(
    String goalId,
    LocalDate date,
    CheckInStatus? Function(TrackedGoal current) change,
  ) => _replace(goalId, (g) {
    final status = change(g);
    return status == null
        ? g
        : TrackedGoal(g.goal, {...g.statuses, date: status});
  });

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
