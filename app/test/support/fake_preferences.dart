import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/settings/domain/preferences_repository.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';

class FakePreferences implements PreferencesRepository {
  LocalDate? opening;
  ThemeChoice? choice;

  /// Las demás pruebas empiezan con la guía ya vista.
  bool guide = true;

  @override
  Future<LocalDate?> lastOpening() async => opening;

  @override
  Future<void> saveOpening(LocalDate date) async => opening = date;

  @override
  Future<bool> guideShown() async => guide;

  @override
  Future<void> saveGuideShown() async => guide = true;

  /// Las demás pruebas empiezan sin la frase del día.
  bool phrase = false;

  @override
  Future<bool> phraseShown() async => phrase;

  @override
  Future<void> savePhraseShown({required bool shown}) async => phrase = shown;

  int? limit;

  @override
  Future<int?> goalLimit() async => limit;

  @override
  Future<void> saveGoalLimit(int value) async => limit = value;

  @override
  Future<ThemeChoice?> theme() async => choice;

  @override
  Future<void> saveTheme(ThemeChoice value) async => choice = value;
}
