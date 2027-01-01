import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/settings/domain/preferences_repository.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';

class PreferencesRepositoryImpl implements PreferencesRepository {
  const PreferencesRepositoryImpl(this._database);

  final AppDatabase _database;

  @override
  Future<LocalDate?> lastOpening() async {
    final value = await _database.readState(StateKey.lastOpening);
    return value == null ? null : LocalDate.parse(value);
  }

  @override
  Future<void> saveOpening(LocalDate date) =>
      _database.writeState(StateKey.lastOpening, '$date');

  @override
  Future<bool> guideShown() async =>
      await _database.readState(StateKey.guideShown) != null;

  @override
  Future<void> saveGuideShown() =>
      _database.writeState(StateKey.guideShown, 'true');

  @override
  Future<bool> phraseShown() async =>
      await _database.readState(StateKey.dailyPhrase) != 'false';

  @override
  Future<void> savePhraseShown({required bool shown}) =>
      _database.writeState(StateKey.dailyPhrase, '$shown');

  @override
  Future<int?> goalLimit() async =>
      int.tryParse(await _database.readState(StateKey.goalLimit) ?? '');

  @override
  Future<void> saveGoalLimit(int limit) =>
      _database.writeState(StateKey.goalLimit, '$limit');

  @override
  Future<ThemeChoice?> theme() async =>
      ThemeChoice.values.asNameMap()[await _database.readState(StateKey.theme)];

  @override
  Future<void> saveTheme(ThemeChoice choice) =>
      _database.writeState(StateKey.theme, choice.name);
}
