import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

/// El tiempo se calcula por diferencia de horas y no contando segundos: da
/// igual si Android duerme, cierra la app o se reinicia (RF-21.3).
final class GoalTimer extends Equatable {
  const GoalTimer({
    required this.goalId,
    required this.date,
    required this.duration,
    this.accumulated = Duration.zero,
    this.runningSince,
  });

  final String goalId;

  /// El día en que se inició, aunque termine después de medianoche (S-70).
  final LocalDate date;
  final Duration duration;

  /// Lo contado antes de la última pausa.
  final Duration accumulated;

  /// Nulo si está en pausa.
  final DateTime? runningSince;

  bool get isPaused => runningSince == null;

  /// Nulo si está en pausa.
  DateTime? get endsAt => runningSince?.add(duration - accumulated);

  Duration elapsed(DateTime now) {
    final since = runningSince;
    if (since == null) return accumulated;
    final running = now.difference(since);
    // Un reloj atrasado a mano no quita lo ya contado.
    return accumulated + (running.isNegative ? Duration.zero : running);
  }

  Duration remaining(DateTime now) {
    final left = duration - elapsed(now);
    return left.isNegative ? Duration.zero : left;
  }

  bool isOver(DateTime now) => remaining(now) == Duration.zero;

  GoalTimer paused(DateTime now) => _with(elapsed(now), null);

  GoalTimer resumed(DateTime now) => isPaused ? _with(accumulated, now) : this;

  GoalTimer _with(Duration accumulated, DateTime? runningSince) => GoalTimer(
    goalId: goalId,
    date: date,
    duration: duration,
    accumulated: accumulated,
    runningSince: runningSince,
  );

  @override
  List<Object?> get props => [
    goalId,
    date,
    duration,
    accumulated,
    runningSince,
  ];
}
