import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

enum GoalOperation { update, delete, restore }

/// Cada escritura guarda el cambio y su operación pendiente juntos, o ninguno.
abstract interface class GoalsRepository {
  /// Metas activas, en orden de creación.
  Stream<List<TrackedGoal>> watchGoals();

  /// Metas en «Borradas», incluidas las que ya vencieron.
  Stream<List<Goal>> watchDeleted();

  Future<Result<void, GoalFailure>> create(Goal goal);

  /// Aplica [change] a la meta guardada. Si no cambia nada, no escribe.
  Future<Result<void, GoalFailure>> update(
    String id,
    GoalOperation operation,
    Goal Function(TrackedGoal current) change,
  );

  /// [change] recibe la meta actual y devuelve lo del día, o nulo si no
  /// hay nada que registrar.
  Future<Result<void, GoalFailure>> record(
    String goalId,
    LocalDate date,
    DayRecord? Function(TrackedGoal current) change,
  );

  /// Toma o quita el descanso de una fecha.
  Future<Result<void, GoalFailure>> setRest(
    LocalDate date, {
    required bool resting,
  });
}
