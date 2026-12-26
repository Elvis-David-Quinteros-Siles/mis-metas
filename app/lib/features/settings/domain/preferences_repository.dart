import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';

/// Datos que viven solo en este teléfono.
abstract interface class PreferencesRepository {
  Future<LocalDate?> lastOpening();

  Future<void> saveOpening(LocalDate date);

  /// Si ya se ofreció la guía de inicio a la cuenta de este teléfono.
  Future<bool> guideShown();

  Future<void> saveGuideShown();

  Future<ThemeChoice?> theme();

  Future<void> saveTheme(ThemeChoice choice);
}
