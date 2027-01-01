import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/settings/domain/preferences_repository.dart';

/// Desde cuántas metas al día se sugiere empezar con menos (RF-26.6).
class GoalLimit {
  const GoalLimit(this._preferences);

  final PreferencesRepository _preferences;

  static bool allows(int limit) =>
      limit >= GoalUseCases.fewestManyGoals &&
      limit <= GoalUseCases.mostManyGoals;

  Future<int> read() async {
    final saved = await _preferences.goalLimit();
    return saved != null && allows(saved) ? saved : GoalUseCases.manyGoals;
  }

  Future<void> save(int limit) => _preferences.saveGoalLimit(limit);
}
