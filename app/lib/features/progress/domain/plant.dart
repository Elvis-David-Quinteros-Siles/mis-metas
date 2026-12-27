import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

/// Las etapas y el total de días en que empieza cada una (S-90).
enum PlantStage {
  seed(0),
  sprout(1),
  leaves(10),
  young(30),
  sapling(75),
  youngTree(150),
  fruitTree(300),
  greatTree(600);

  const PlantStage(this.from);

  final int from;
}

/// Una sola planta para todas las metas. Los días sin cumplir no la tocan
/// (RF-18.1, RF-18.2).
final class Plant extends Equatable {
  const Plant(this.days);

  /// [goals] incluye las de «Borradas»; [purgedDays], las ya eliminadas (S-65).
  Plant.of(Iterable<TrackedGoal> goals, {int purgedDays = 0})
    : days = goals.fold(purgedDays, (sum, goal) => sum + goal.fulfilledDays);

  final int days;

  PlantStage get stage => PlantStage.values.lastWhere((s) => days >= s.from);

  /// Nulo en la última etapa.
  int? get daysToNext => stage == PlantStage.values.last
      ? null
      : PlantStage.values[stage.index + 1].from - days;

  @override
  List<Object?> get props => [days];
}
