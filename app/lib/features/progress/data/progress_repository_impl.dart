import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/data/goal_store.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/progress/data/progress_mapper.dart';
import 'package:mismetas/features/progress/domain/achievement.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/progress.dart';
import 'package:mismetas/features/progress/domain/progress_repository.dart';
import 'package:mismetas/features/progress/domain/reward.dart';

class ProgressRepositoryImpl implements ProgressRepository {
  ProgressRepositoryImpl(this._db, this._newId) : _goals = GoalStore(_db);

  final AppDatabase _db;
  final String Function() _newId;
  final GoalStore _goals;

  @override
  Stream<Progress> watch() => _db
      .customSelect(
        'select 1',
        readsFrom: {
          _db.goals,
          _db.goalSchedules,
          _db.checkIns,
          _db.restDays,
          _db.challenges,
          _db.rewards,
          _db.celebrations,
          _db.appStates,
        },
      )
      .watch()
      .asyncMap((_) => _db.transaction(_read))
      .distinct();

  Future<Progress> _read() async => Progress(
    allGoals: [
      for (final (goal, _) in await _goals.load((_) => const Constant(true)))
        goal,
    ],
    purgedDays: int.parse(await _db.readState(StateKey.purgedDays) ?? '0'),
    challenges: [
      for (final row
          in await (_db.select(_db.challenges)..orderBy([
                (c) => OrderingTerm(expression: c.startedOn),
                (c) => OrderingTerm(expression: c.id),
              ]))
              .get())
        row.toDomain(),
    ],
    rewards: [
      for (final row in await (_db.select(
        _db.rewards,
      )..where((r) => r.removed.not())).get())
        row.toDomain(),
    ],
    celebrated: {
      for (final row in await _db.select(_db.celebrations).get())
        (goalId: row.goalId, milestone: row.milestone),
    },
    previousAchievements:
        await _db.readState(StateKey.previousAchievements) != null,
  );

  @override
  Future<Result<void, GoalFailure>> startChallenge(
    Challenge challenge, {
    Reward? reward,
  }) => _write(challenge.goalId, () async {
    final active =
        await (_db.select(_db.challenges)..where(
              (c) => c.goalId.equals(challenge.goalId) & c.endedOn.isNull(),
            ))
            .get();
    if (active.isNotEmpty) return;
    await _db.into(_db.challenges).insert(challenge.toRow());
    await _enqueue('startChallenge', challenge.id, {
      'id': challenge.id,
      'goalId': challenge.goalId,
      'days': challenge.days,
      'startedOn': '${challenge.startedOn}',
    });
    if (reward != null) await _saveReward(reward, removed: false);
  });

  @override
  Future<Result<void, GoalFailure>> endChallenge(Challenge ended) =>
      _write(ended.goalId, () async {
        final changed =
            await (_db.update(_db.challenges)
                  ..where((c) => c.id.equals(ended.id) & c.endedOn.isNull()))
                .write(ended.toRow());
        if (changed == 0) return;
        // Lleva el id de la meta: el reto puede cambiar de id (S-77).
        await _enqueue('endChallenge', ended.goalId, {
          'id': ended.id,
          'end': ended.ending!.wireName,
          'endedOn': '${ended.endedOn}',
        });
      });

  @override
  Future<Result<void, GoalFailure>> saveReward(Reward reward) =>
      _write(reward.goalId, () => _saveReward(reward, removed: false));

  @override
  Future<Result<void, GoalFailure>> removeReward(Reward reward) =>
      _write(reward.goalId, () => _saveReward(reward, removed: true));

  Future<void> _saveReward(Reward wanted, {required bool removed}) async {
    final current = await _db.sameReward(
      wanted.goalId,
      wanted.milestone,
      wanted.challengeId,
    );
    final id = current?.id ?? wanted.id;
    final row = wanted.toRow(removed: removed).copyWith(id: Value(id));
    if (current != null &&
        current.content == row.content.value &&
        current.enjoyedOn == row.enjoyedOn.value &&
        current.removed == removed) {
      return;
    }
    await _db.into(_db.rewards).insertOnConflictUpdate(row);
    await _enqueue('saveReward', id, {
      'id': id,
      'goalId': wanted.goalId,
      'milestone': wanted.milestone,
      'challengeId': wanted.challengeId,
      'text': row.content.value,
      'enjoyedOn': row.enjoyedOn.value,
      'removed': removed,
    });
  }

  @override
  Future<void> markCelebrated(Iterable<AchievementKey> achievements) => _db
      .markCelebrated([for (final a in achievements) (a.goalId, a.milestone)]);

  @override
  Future<void> forgetPreviousAchievements() => (_db.delete(
    _db.appStates,
  )..where((s) => s.key.equals(StateKey.previousAchievements.name))).go();

  /// Todo lo que ocurre en [action] se guarda junto, o no se guarda.
  Future<Result<void, GoalFailure>> _write(
    String goalId,
    Future<void> Function() action,
  ) async {
    try {
      final isFound = await _db.transaction(() async {
        final goal =
            await (_db.select(_db.goals)
                  ..where((g) => g.id.equals(goalId) & g.deletedAt.isNull()))
                .getSingleOrNull();
        if (goal != null) await action();
        return goal != null;
      });
      return isFound ? const Ok(null) : const Err(GoalFailure.notFound);
    } on Exception {
      return const Err(GoalFailure.storage);
    }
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
}
