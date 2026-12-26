import 'package:mismetas/features/goals/domain/goals_repository.dart';
import 'package:mismetas/features/settings/domain/preferences_repository.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

/// Decide si se abre la guía de inicio (RF-02.1, S-45).
class Guide {
  const Guide(this._preferences, this._goals, this._sync);

  final PreferencesRepository _preferences;
  final GoalsRepository _goals;
  final SyncRepository _sync;

  /// Avisa una vez, cuando ya se sabe que la cuenta no tiene metas. Después de
  /// eso, o si las tiene, no vuelve a avisar en este teléfono.
  Stream<void> opening() async* {
    if (await _preferences.guideShown()) return;
    await for (final downloading in _sync.watchFirstDownload()) {
      if (downloading) continue;
      final isNew =
          (await _goals.watchGoals().first).isEmpty &&
          (await _goals.watchDeleted().first).isEmpty;
      await _preferences.saveGuideShown();
      if (isNew) yield null;
      return;
    }
  }
}
