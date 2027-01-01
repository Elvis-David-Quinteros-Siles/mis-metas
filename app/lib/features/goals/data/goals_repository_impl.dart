import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/data/goal_store.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goals_repository.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

class GoalsRepositoryImpl implements GoalsRepository {
  GoalsRepositoryImpl(this._db, this._newId, this._now)
    : _goals = GoalStore(_db);

  final AppDatabase _db;
  final GoalStore _goals;
  final String Function() _newId;
  final DateTime Function() _now;

  @override
  Stream<List<TrackedGoal>> watchGoals() => _onChange()
      .asyncMap((_) => _goals.load((goal) => goal.deletedAt.isNull()))
      .map((rows) => [for (final row in rows) row.$1]);

  @override
  Stream<List<Goal>> watchDeleted() => _onChange()
      .asyncMap((_) => _goals.load((goal) => goal.deletedAt.isNotNull()))
      .map((rows) => [for (final row in rows) row.$1.goal]);

  @override
  Future<Result<void, GoalFailure>> create(Goal goal) => _write(() async {
    await _goals.save(goal);
    await _enqueue('createGoal', goal.id, goal.toCreateInput());
    await _savePhoto(goal);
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
    await _goals.save(goal);
    final input = switch (operation) {
      GoalOperation.update => goal.toUpdateInput(
        current.goal,
        LocalDate.of(_now()),
      ),
      GoalOperation.delete || GoalOperation.restore => {'id': id},
    };
    if (goal.details.photoId != current.goal.details.photoId) {
      await _savePhoto(goal);
      // Cambió solo la foto: se envía al terminar de subirla.
      if (input.keys.every({'id', 'baseRevision'}.contains)) return null;
    }
    await _enqueue('${operation.name}Goal', id, input);
    return null;
  });

  @override
  Future<Result<void, GoalFailure>> record(
    String goalId,
    LocalDate date,
    DayRecord? Function(TrackedGoal current) change,
  ) => _changeDay(goalId, date, (current) {
    final record = change(current);
    if (record == null) return null;
    return (
      record: record,
      operation: 'recordCheckIn',
      input: {
        'status': record.status.wireName,
        'skipped': record.skipped,
        'reason': ?record.reason?.reason.wireName,
        'reasonText': ?record.reason?.text,
        'doneHour': ?record.hour,
      },
    );
  });

  @override
  Future<Result<void, GoalFailure>> addAmount(
    String goalId,
    LocalDate date,
    DayAddition? Function(TrackedGoal current) change,
  ) => _changeDay(goalId, date, (current) {
    final addition = change(current);
    if (addition == null) return null;
    return (
      record: addition.record,
      operation: 'addAmount',
      input: {'delta': addition.delta, 'doneHour': ?addition.hour},
    );
  });

  Future<Result<void, GoalFailure>> _changeDay(
    String goalId,
    LocalDate date,
    ({DayRecord record, String operation, Map<String, Object?> input})?
    Function(TrackedGoal current)
    change,
  ) => _write(() async {
    final found = await _find(goalId);
    if (found == null) return GoalFailure.notFound;
    final (current, checkInIds) = found;
    if (date < current.goal.createdOn) return GoalFailure.dateNotAllowed;
    final changed = change(current);
    if (changed == null || changed.record == current.recordOn(date)) {
      return null;
    }
    final id = checkInIds[date] ?? _newId();
    await _db
        .into(_db.checkIns)
        .insertOnConflictUpdate(
          changed.record.toRow(id: id, goalId: goalId, localDate: '$date'),
        );
    await _enqueue(changed.operation, id, {
      'id': id,
      'goalId': goalId,
      'localDate': '$date',
      ...changed.input,
    });
    return null;
  });

  @override
  Future<Result<void, GoalFailure>> setRest(
    LocalDate date, {
    required bool resting,
  }) => _write(() async {
    final current = await (_db.select(
      _db.restDays,
    )..where((r) => r.localDate.equals('$date'))).getSingleOrNull();
    if ((current?.resting ?? false) == resting) return null;
    await _db
        .into(_db.restDays)
        .insertOnConflictUpdate(
          RestDaysCompanion.insert(localDate: '$date', resting: resting),
        );
    await _enqueue('setRestDay', '$date', {
      'localDate': '$date',
      'resting': resting,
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

  /// Anota la foto nueva para subirla, u olvida la que ya no hace falta.
  Future<void> _savePhoto(Goal goal) => switch (goal.details.photoId) {
    null => (_db.delete(
      _db.pendingPhotos,
    )..where((p) => p.goalId.equals(goal.id))).go(),
    final photoId =>
      _db
          .into(_db.pendingPhotos)
          .insertOnConflictUpdate(
            PendingPhotosCompanion.insert(
              goalId: goal.id,
              photoId: photoId,
              rejected: const Value(false),
            ),
          ),
  };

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

  Stream<void> _onChange() => _db.watchTables({
    _db.goals,
    _db.goalSchedules,
    _db.checkIns,
    _db.restDays,
  });

  Future<StoredGoal?> _find(String id) async {
    final goal = await _goals.find(id);
    return goal == null || goal.$1.goal.isExpired(_now()) ? null : goal;
  }
}
