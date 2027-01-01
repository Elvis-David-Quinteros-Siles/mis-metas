import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/planner/domain/planner.dart';

enum PlannerFailure {
  textRequired,
  textTooLong,
  whyTooLong,
  stepRequired,
  tooManySteps,
  stepsLeft,
  tooManyChosen,
  storage,
}

abstract interface class PlannerRepository {
  Stream<Planner> watch();

  /// Guarda y quita todo lo que se pide, con sus operaciones pendientes, o nada.
  Future<Result<void, PlannerFailure>> save(
    Iterable<PlannerItem> items, {
    Iterable<PlannerItem> removed,
  });

  /// Una meta grande se va con sus pasos (S-133).
  Future<Result<void, PlannerFailure>> remove(PlannerItem item);
}
