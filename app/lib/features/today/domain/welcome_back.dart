import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/settings/domain/preferences_repository.dart';

/// El regreso después de faltar (RF-11).
class WelcomeBack {
  const WelcomeBack(this._preferences);

  static const _daysAway = 3;

  final PreferencesRepository _preferences;

  /// Anota la apertura. Verdadero si la anterior fue hace 3 días o más.
  Future<bool> registerOpening(LocalDate today) async {
    final last = await _preferences.lastOpening();
    if (last != today) await _preferences.saveOpening(today);
    return last != null && last.daysUntil(today) >= _daysAway;
  }

  /// La primera meta en rescate de hoy o, si no hay, la primera sin marcar
  /// (S-06).
  static TrackedGoal? suggestion(List<TrackedGoal> goals, LocalDate today) {
    final pending = goals
        .where((g) => g.goal.isScheduledOn(today) && !g.isFulfilledOn(today))
        .toList();
    return pending.where((g) => g.needsRescue(today)).firstOrNull ??
        pending.firstOrNull;
  }
}
