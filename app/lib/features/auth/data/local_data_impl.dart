import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/auth/domain/local_data.dart';

class LocalDataImpl implements LocalData {
  const LocalDataImpl(this._database);

  final AppDatabase _database;

  @override
  Future<String?> owner() => _database.readState(StateKey.owner);

  @override
  Future<void> saveOwner(String userId) =>
      _database.writeState(StateKey.owner, userId);

  @override
  Future<bool> hasGoals() => _hasRows(_database.goals);

  @override
  Future<bool> hasPendingChanges() => _hasRows(_database.pendingOperations);

  Future<bool> _hasRows(TableInfo<Table, Object?> table) async =>
      await (_database.select(table)..limit(1)).getSingleOrNull() != null;

  @override
  Future<void> clear() => _database.transaction(() async {
    await _database.delete(_database.pendingOperations).go();
    await _database.delete(_database.reminderRows).go();
    await _database.delete(_database.checkIns).go();
    await _database.delete(_database.goalSchedules).go();
    await _database.delete(_database.goals).go();
    await (_database.delete(
      _database.appStates,
    )..where((row) => row.key.equals(StateKey.theme.name).not())).go();
  });
}
