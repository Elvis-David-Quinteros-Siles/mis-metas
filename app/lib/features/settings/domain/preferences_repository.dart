import 'package:mismetas/features/goals/domain/local_date.dart';

/// Datos que viven solo en este teléfono.
abstract interface class PreferencesRepository {
  Future<LocalDate?> lastOpening();

  Future<void> saveOpening(LocalDate date);
}
