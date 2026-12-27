import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/progress/domain/achievement.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/progress.dart';
import 'package:mismetas/features/progress/domain/reward.dart';

/// Cada escritura guarda el cambio y su operación pendiente juntos, o ninguno.
abstract interface class ProgressRepository {
  Stream<Progress> watch();

  /// No hace nada si la meta ya tiene un reto activo (RF-19.4).
  Future<Result<void, GoalFailure>> startChallenge(
    Challenge challenge, {
    Reward? reward,
  });

  /// Un reto ya terminado no cambia (S-76).
  Future<Result<void, GoalFailure>> endChallenge(Challenge ended);

  /// Reemplaza el premio que ya tenía ese logro o reto.
  Future<Result<void, GoalFailure>> saveReward(Reward reward);

  Future<Result<void, GoalFailure>> removeReward(Reward reward);

  /// Se queda en este teléfono (S-63).
  Future<void> markCelebrated(Iterable<AchievementKey> achievements);

  Future<void> forgetPreviousAchievements();
}
