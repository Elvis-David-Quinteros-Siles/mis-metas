import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goals_repository.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

class GoalsRepositoryImpl implements GoalsRepository {
  GoalsRepositoryImpl(this._db, this._newId, this._now);

  final AppDatabase _db;
  final String Function() _newId;
  final DateTime Function() _now;

  @override
  Stream<List<TrackedGoal>> watchGoals() => _onChange()
      .asyncMap((_) => _load((goal) => goal.deletedAt.isNull()))
      .map((rows) => [for (final row in rows) row.$1]);

  @override
  Stream<List<Goal>> watchDeleted() => _onChange()
      .asyncMap((_) => _load((goal) => goal.deletedAt.isNotNull()))
      .map((rows) => [for (final row in rows) row.$1.goal]);

  @override
  Future<Result<void, GoalFailure>> create(Goal goal) => _write(() async {
    await _save(goal);
    await _enqueue('createGoal', goal.id, goal.toCreateInput());
    return null;
  });

  @override
  Future<Result<void, GoalFailure>> update(
    String id,
    GoalOperation operation,
    Goal Function(TrackedGoal current) change,
  ) => _write(() async {
    final current = (await _find(id))?.$1;
    if (current == null) return GoalFailure.notFound;
    final goal = change(current);
    if (goal == current.goal) return null;
    await _save(goal);
    await _enqueue('${operation.name}Goal', id, switch (operation) {
      GoalOperation.update => goal.toUpdateInput(current.goal),
      GoalOperation.delete || GoalOperation.restore => {'id': id},
    });
    return null;
  });

  @override
  Future<Result<void, GoalFailure>> record(
    String goalId,
    LocalDate date,
    CheckInStatus? Function(TrackedGoal current) change,
  ) => _write(() async {
    final found = await _find(goalId);
    if (found == null) return GoalFailure.notFound;
    final (current, checkInIds) = found;
    if (date < current.goal.createdOn) return GoalFailure.dateNotAllowed;
    final status = change(current);
    if (status == null || status == current.statuses[date]) return null;
    final id = checkInIds[date] ?? _newId();
    await _db
        .into(_db.checkIns)
        .insertOnConflictUpdate(
          CheckInsCompanion.insert(
            id: id,
            goalId: goalId,
            localDate: '$date',
            status: status.wireName,
          ),
        );
    await _enqueue('recordCheckIn', id, {
      'id': id,
      'goalId': goalId,
      'localDate': '$date',
      'status': status.wireName,
    });
    return null;
  });

  /// Todo lo que ocurre en [action] se guarda junto, o no se guarda.
  Future<Result<void, GoalFailure>> _write(
    Future<GoalFailure?> Function() action,
  ) async {
    try {
      final failure = await _db.transaction(action);
      return failure == null ? const Ok(null) : Err(failure);
    } on Exception {
      return const Err(GoalFailure.storage);
    }
  }

  Future<void> _save(Goal goal) async {
    await _db.into(_db.goals).insertOnConflictUpdate(goal.toRow());
    await (_db.delete(
      _db.goalSchedules,
    )..where((s) => s.goalId.equals(goal.id))).go();
    await _db.batch(
      (batch) => batch.insertAll(_db.goalSchedules, [
        for (final s in goal.schedules)
          GoalSchedulesCompanion.insert(
            goalId: goal.id,
            effectiveFrom: '${s.effectiveFrom}',
            daysMask: s.daysMask,
          ),
      ]),
    );
  }

  Future<void> _enqueue(
    String type,
    String entityId,
    Map<String, Object?> payload,
  ) => _db
      .into(_db.pendingOperations)
      .insert(
        PendingOperationsCompanion.insert(
          operationId: _newId(),
          type: type,
          entityId: entityId,
          payload: jsonEncode(payload),
        ),
      );

  Stream<void> _onChange() => _db
      .customSelect(
        'select 1',
        readsFrom: {_db.goals, _db.goalSchedules, _db.checkIns},
      )
      .watch();

  Future<_Loaded?> _find(String id) async {
    final goal = (await _load((g) => g.id.equals(id))).firstOrNull;
    return goal == null || goal.$1.goal.isExpired(_now()) ? null : goal;
  }

  Future<List<_Loaded>> _load(
    Expression<bool> Function($GoalsTable goal) filter,
  ) => _db.transaction(() async {
    final goals =
        await (_db.select(_db.goals)
              ..where(filter)
              ..orderBy([
                (g) => OrderingTerm(expression: g.createdOn),
                (g) => OrderingTerm(expression: g.id),
              ]))
            .get();
    if (goals.isEmpty) return [];
    final ids = _db.selectOnly(_db.goals)
      ..addColumns([_db.goals.id])
      ..where(filter(_db.goals));
    final schedules =
        await (_db.select(_db.goalSchedules)
              ..where((s) => s.goalId.isInQuery(ids))
              ..orderBy([(s) => OrderingTerm(expression: s.effectiveFrom)]))
            .get();
    final checkIns = await (_db.select(
      _db.checkIns,
    )..where((c) => c.goalId.isInQuery(ids))).get();

    final schedulesOf = <String, List<ScheduleRow>>{};
    for (final s in schedules) {
      (schedulesOf[s.goalId] ??= []).add(s);
    }
    final checkInsOf = <String, List<CheckInRow>>{};
    for (final c in checkIns) {
      (checkInsOf[c.goalId] ??= []).add(c);
    }
    return [
      for (final goal in goals)
        (
          TrackedGoal(goal.toDomain(schedulesOf[goal.id] ?? const []), {
            for (final c in checkInsOf[goal.id] ?? const <CheckInRow>[])
              LocalDate.parse(c.localDate): c.domainStatus,
          }),
          {
            for (final c in checkInsOf[goal.id] ?? const <CheckInRow>[])
              LocalDate.parse(c.localDate): c.id,
          },
        ),
    ];
  });
}

/// Una meta y el id de cada registro.
typedef _Loaded = (TrackedGoal, Map<LocalDate, String>);
