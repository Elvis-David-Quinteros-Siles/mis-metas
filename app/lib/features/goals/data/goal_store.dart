import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

/// Una meta y el id de cada registro.
typedef StoredGoal = (TrackedGoal, Map<LocalDate, String>);

/// Lee y escribe metas completas. La usan las metas y la sincronización.
class GoalStore {
  const GoalStore(this._db);

  final AppDatabase _db;

  Future<void> save(Goal goal) async {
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
            weeklyTimes: Value(s.weeklyTimes),
          ),
      ]),
    );
  }

  Future<StoredGoal?> find(String id) async =>
      (await load((g) => g.id.equals(id))).firstOrNull;

  Future<List<StoredGoal>> load(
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

    final restDays = {
      for (final day in await (_db.select(
        _db.restDays,
      )..where((r) => r.resting)).get())
        LocalDate.parse(day.localDate),
    };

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
          TrackedGoal(
            goal.toDomain(schedulesOf[goal.id] ?? const []),
            {
              for (final c in checkInsOf[goal.id] ?? const <CheckInRow>[])
                LocalDate.parse(c.localDate): c.domainStatus,
            },
            amounts: {
              for (final c in checkInsOf[goal.id] ?? const <CheckInRow>[])
                if (c.amount > 0 || c.target != null)
                  LocalDate.parse(c.localDate): (
                    amount: c.amount,
                    target: c.target,
                  ),
            },
            skipped: {
              for (final c in checkInsOf[goal.id] ?? const <CheckInRow>[])
                if (c.skipped) LocalDate.parse(c.localDate),
            },
            restDays: restDays,
            hours: {
              for (final c in checkInsOf[goal.id] ?? const <CheckInRow>[])
                LocalDate.parse(c.localDate): ?c.doneHour,
            },
            reasons: {
              for (final c in checkInsOf[goal.id] ?? const <CheckInRow>[])
                LocalDate.parse(c.localDate): ?reasonOf(c.reason, c.reasonText),
            },
          ),
          {
            for (final c in checkInsOf[goal.id] ?? const <CheckInRow>[])
              LocalDate.parse(c.localDate): c.id,
          },
        ),
    ];
  });
}
