import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

/// Una meta con sus registros. Aquí viven la racha y el rescate (P-06).
final class TrackedGoal extends Equatable {
  const TrackedGoal(this.goal, this.statuses);

  final Goal goal;
  final Map<LocalDate, CheckInStatus> statuses;

  CheckInStatus statusOn(LocalDate date) =>
      statuses[date] ?? CheckInStatus.none;

  bool isFulfilledOn(LocalDate date) => statusOn(date).isFulfilled;

  /// Días programados cumplidos seguidos. Hoy sin marcar no la rompe.
  int streak(LocalDate today) {
    var count = isScheduledAndFulfilled(today) ? 1 : 0;
    for (final date in _scheduledBefore(today)) {
      if (!isFulfilledOn(date)) break;
      count++;
    }
    return count;
  }

  /// Los dos últimos días programados pasaron sin cumplir, y hoy tampoco está
  /// marcada (S-01).
  bool needsRescue(LocalDate today) {
    if (isFulfilledOn(today)) return false;
    final last = _scheduledBefore(today).take(2).toList();
    return last.length == 2 && !last.any(isFulfilledOn);
  }

  bool isScheduledAndFulfilled(LocalDate date) =>
      goal.isScheduledOn(date) && isFulfilledOn(date);

  /// Del más reciente al más antiguo.
  Iterable<LocalDate> _scheduledBefore(LocalDate today) sync* {
    for (
      var date = today.addDays(-1);
      date >= goal.createdOn;
      date = date.addDays(-1)
    ) {
      if (goal.isScheduledOn(date)) yield date;
    }
  }

  @override
  List<Object?> get props => [goal, statuses];

  @override
  bool get stringify => false;
}
