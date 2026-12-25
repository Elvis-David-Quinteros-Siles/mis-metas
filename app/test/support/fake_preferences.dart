import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/settings/domain/preferences_repository.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';

class FakePreferences implements PreferencesRepository {
  LocalDate? opening;
  ThemeChoice? choice;

  @override
  Future<LocalDate?> lastOpening() async => opening;

  @override
  Future<void> saveOpening(LocalDate date) async => opening = date;

  @override
  Future<ThemeChoice?> theme() async => choice;

  @override
  Future<void> saveTheme(ThemeChoice value) async => choice = value;
}
