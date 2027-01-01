import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/photo_files.dart';
import 'package:mismetas/features/auth/domain/local_data.dart';
import 'package:mismetas/features/journal/data/journal_store.dart';
import 'package:mismetas/features/planner/data/planner_store.dart';

class LocalDataImpl implements LocalData {
  const LocalDataImpl(this._database, this._photos);

  final AppDatabase _database;
  final PhotoFiles _photos;

  @override
  Future<String?> owner() => _database.readState(StateKey.owner);

  @override
  Future<void> saveOwner(String userId) =>
      _database.writeState(StateKey.owner, userId);

  @override
  Future<bool> hasGoals() => _hasRows(_database.goals);

  @override
  Future<bool> hasPendingChanges() async =>
      await _hasRows(_database.pendingOperations) ||
      await _hasRows(_database.pendingPhotos) ||
      // Solo está en este teléfono (S-110).
      await _hasRows(_database.noteConflicts);

  Future<bool> _hasRows(TableInfo<Table, Object?> table) async =>
      await (_database.select(table)..limit(1)).getSingleOrNull() != null;

  @override
  Future<void> clear() async {
    await _photos.clear();
    await _clearDatabase();
  }

  Future<void> _clearDatabase() => _database.transaction(() async {
    await _database.delete(_database.pendingPhotos).go();
    await _database.delete(_database.pendingOperations).go();
    await _database.delete(_database.reminderRows).go();
    await _database.delete(_database.checkIns).go();
    await _database.delete(_database.restDays).go();
    await _database.delete(_database.areas).go();
    await PlannerStore(_database).clear();
    await JournalStore(_database).clear();
    await _database.delete(_database.challenges).go();
    await _database.delete(_database.rewards).go();
    await _database.delete(_database.celebrations).go();
    await _database.delete(_database.chatMessages).go();
    await _database.delete(_database.goalSchedules).go();
    await _database.delete(_database.goals).go();
    await (_database.delete(
      _database.appStates,
    )..where((row) => row.key.equals(StateKey.theme.name).not())).go();
  });
}
