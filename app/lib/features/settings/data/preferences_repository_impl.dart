import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/settings/domain/preferences_repository.dart';

class PreferencesRepositoryImpl implements PreferencesRepository {
  const PreferencesRepositoryImpl(this._database);

  static const _lastOpening = 'lastOpening';

  final AppDatabase _database;

  @override
  Future<LocalDate?> lastOpening() async {
    final value = await _query(_lastOpening).getSingleOrNull();
    return value == null ? null : LocalDate.parse(value);
  }

  @override
  Future<void> saveOpening(LocalDate date) => _save(_lastOpening, '$date');

  Selectable<String> _query(String key) => (_database.select(
    _database.appStates,
  )..where((row) => row.key.equals(key))).map((row) => row.value);

  Future<void> _save(String key, String value) => _database
      .into(_database.appStates)
      .insertOnConflictUpdate(
        AppStatesCompanion.insert(key: key, value: value),
      );
}
