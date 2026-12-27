import 'package:mismetas/features/settings/domain/preferences_repository.dart';

/// Si Hoy muestra la frase del día (RF-22.3).
class PhraseUseCases {
  const PhraseUseCases(this._preferences);

  final PreferencesRepository _preferences;

  Future<bool> isShown() => _preferences.phraseShown();

  Future<void> show({required bool shown}) =>
      _preferences.savePhraseShown(shown: shown);
}
