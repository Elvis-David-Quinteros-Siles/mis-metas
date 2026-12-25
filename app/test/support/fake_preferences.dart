import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/settings/domain/preferences_repository.dart';

class FakePreferences implements PreferencesRepository {
  LocalDate? opening;

  @override
  Future<LocalDate?> lastOpening() async => opening;

  @override
  Future<void> saveOpening(LocalDate date) async => opening = date;
}
