import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

/// Lo que se guarda de una meta en un día.
typedef DayRecord = ({CheckInStatus status, bool skipped});

/// Una meta con sus registros. Aquí viven la racha y el rescate (P-06), y la
/// única regla de si a la meta le toca un día.
final class TrackedGoal extends Equatable {
  const TrackedGoal(
    this.goal,
    this.statuses, {
    this.skipped = const {},
    this.restDays = const {},
  });

  final Goal goal;
  final Map<LocalDate, CheckInStatus> statuses;

  /// Los días con «Hoy no puedo» (RF-16.2).
  final Set<LocalDate> skipped;

  /// Los días de descanso, que son los mismos para todas las metas (RF-16.1).
  final Set<LocalDate> restDays;

  CheckInStatus statusOn(LocalDate date) =>
      statuses[date] ?? CheckInStatus.none;

  /// Nulo si ese día no tiene registro.
  DayRecord? recordOn(LocalDate date) => switch (statuses[date]) {
    null => null,
    final status => (status: status, skipped: skipped.contains(date)),
  };

  bool isFulfilledOn(LocalDate date) => statusOn(date).isFulfilled;

  /// Un día programado, salvo que sea descanso o «Hoy no puedo». Lo cumplido
  /// cuenta siempre (RF-16.3, RF-16.7).
  bool isDueOn(LocalDate date) =>
      goal.isScheduledOn(date) && (isFulfilledOn(date) || !_isExcused(date));

  /// Estaba programada, pero ese día no toca.
  bool isOffOn(LocalDate date) =>
      goal.isScheduledOn(date) && !isFulfilledOn(date) && _isExcused(date);

  bool _isExcused(LocalDate date) =>
      skipped.contains(date) || restDays.contains(date);

  /// Todos los días cumplidos, también si después cambió el horario (S-75).
  int get fulfilledDays => statuses.values.where((s) => s.isFulfilled).length;

  /// Días que tocaban cumplidos seguidos, desde el último «Empezar de nuevo».
  /// Hoy sin marcar no la rompe.
  int streak(LocalDate today) {
    var count = isDueOn(today) && isFulfilledOn(today) ? 1 : 0;
    for (final date in _dueBefore(today)) {
      if (!isFulfilledOn(date)) break;
      count++;
    }
    return count;
  }

  /// La serie más larga de todo el historial, sin mirar los reinicios (S-74).
  int bestStreak(LocalDate today) {
    var best = 0;
    var count = 0;
    for (var date = goal.createdOn; date <= today; date = date.addDays(1)) {
      if (!isDueOn(date)) continue;
      if (isFulfilledOn(date)) {
        count++;
        if (count > best) best = count;
      } else if (date != today) {
        count = 0;
      }
    }
    return best;
  }

  /// Los dos últimos días que tocaban pasaron sin cumplir, y hoy tampoco está
  /// marcada (S-01). Lo anterior a «Empezar de nuevo» no cuenta (S-85).
  bool needsRescue(LocalDate today) {
    if (isFulfilledOn(today) || isOffOn(today)) return false;
    final last = _dueBefore(today).take(2).toList();
    return last.length == 2 && !last.any(isFulfilledOn);
  }

  /// Del más reciente al más antiguo.
  Iterable<LocalDate> _dueBefore(LocalDate today) sync* {
    final first = goal.restartedOn ?? goal.createdOn;
    for (var date = today.addDays(-1); date >= first; date = date.addDays(-1)) {
      if (isDueOn(date)) yield date;
    }
  }

  @override
  List<Object?> get props => [goal, statuses, skipped, restDays];

  @override
  bool get stringify => false;
}
