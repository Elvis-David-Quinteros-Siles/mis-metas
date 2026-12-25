import 'package:mismetas/features/settings/domain/preferences_repository.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';

/// El tema se elige y se guarda solo en este teléfono (RF-13).
class ThemeUseCases {
  const ThemeUseCases(this._preferences);

  final PreferencesRepository _preferences;

  Future<ThemeChoice> current() async =>
      await _preferences.theme() ?? ThemeChoice.system;

  Future<void> choose(ThemeChoice choice) => _preferences.saveTheme(choice);
}
