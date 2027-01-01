import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

/// Lo sumado en un día, y la cantidad que tenía la meta ese día.
typedef DayAmount = ({int amount, int? target});

/// Una semana de una meta de veces por semana: «1 de 3» (RF-27.2).
final class WeekProgress extends Equatable {
  const WeekProgress({required this.done, required this.asked});

  final int done;

  /// Nunca más que los días disponibles. Con cero, la semana no cuenta
  /// (RF-27.4).
  final int asked;

  bool get isComplete => asked > 0 && done >= asked;

  @override
  List<Object?> get props => [done, asked];
}

/// Una meta con sus registros. Aquí viven la racha y el rescate (P-06), y la
/// única regla de si a la meta le toca un día.
final class TrackedGoal extends Equatable {
  const TrackedGoal(
    this.goal,
    this.statuses, {
    this.amounts = const {},
    this.skipped = const {},
    this.restDays = const {},
    this.hours = const {},
    this.reasons = const {},
  });

  final Goal goal;
  final Map<LocalDate, CheckInStatus> statuses;

  /// Solo los días en que se sumó algo o la meta tenía cantidad (RF-20).
  final Map<LocalDate, DayAmount> amounts;

  /// Los días con «Hoy no puedo» (RF-16.2).
  final Set<LocalDate> skipped;

  /// Los días de descanso, que son los mismos para todas las metas (RF-16.1).
  final Set<LocalDate> restDays;

  /// La hora local en que se cumplió, sin minutos (S-120). Solo los días que se
  /// marcaron ese mismo día (RF-33.2).
  final Map<LocalDate, int> hours;

  /// Los motivos elegidos en los días de [skipped] (RF-32.4).
  final Map<LocalDate, DayReason> reasons;

  CheckInStatus statusOn(LocalDate date) =>
      statuses[date] ?? CheckInStatus.none;

  int amountOn(LocalDate date) => amounts[date]?.amount ?? 0;

  /// La cantidad por alcanzar en [date], o nulo si se marca de una vez. Un día
  /// anterior conserva la que tenía (RF-20.6).
  int? targetOn(LocalDate date, LocalDate today) {
    final current = goal.details.target;
    return date < today ? amounts[date]?.target ?? current : current;
  }

  /// Nulo si ese día no tiene registro.
  DayRecord? recordOn(LocalDate date) => switch (statuses[date]) {
    null => null,
    final status => DayRecord(
      status: status,
      skipped: skipped.contains(date),
      amount: amountOn(date),
      target: amounts[date]?.target,
      reason: reasons[date],
      hour: hours[date],
    ),
  };

  bool isFulfilledOn(LocalDate date) => statusOn(date).isFulfilled;

  /// Un día programado, salvo que sea descanso o «Hoy no puedo». Lo cumplido
  /// cuenta siempre (RF-16.3, RF-16.7).
  bool isAvailableOn(LocalDate date) =>
      goal.isScheduledOn(date) && (isFulfilledOn(date) || !_isExcused(date));

  /// Un día en que se esperaba la meta. Una de veces por semana no se espera
  /// ningún día concreto (RF-27.5), y uno sin marcar de un hábito para dejar no
  /// dice nada (RF-28.2): de las dos solo cuentan los cumplidos.
  bool isDueOn(LocalDate date) =>
      isAvailableOn(date) &&
      (isFulfilledOn(date) ||
          (goal.weeklyTimesOn(date) == null && !goal.details.quitting));

  /// La semana ya tiene las veces que pedía (RF-27.2).
  bool isWeekCompleteOn(LocalDate date) =>
      goal.weeklyTimesOn(date) != null && (weekOn(date)?.isComplete ?? false);

  /// Se puede marcar ese día y todavía hace falta. No significa que esté
  /// pendiente: para eso está [isDueOn].
  bool isOpenOn(LocalDate date) =>
      isAvailableOn(date) && !isFulfilledOn(date) && !isWeekCompleteOn(date);

  /// La semana de [date], o nulo si ninguno de sus días es de una meta de veces
  /// por semana.
  WeekProgress? weekOn(LocalDate date) =>
      _week(date.monday, goal.createdOn).progress;

  /// Solo cuentan los días desde [first].
  ({WeekProgress? progress, bool hasFixedDays}) _week(
    LocalDate monday,
    LocalDate first,
  ) {
    int? times;
    var available = 0;
    var done = 0;
    var hasFixedDays = false;
    for (var i = 0; i < 7; i++) {
      final date = monday.addDays(i);
      if (date < first) continue;
      final schedule = goal.scheduleOn(date);
      if (schedule == null || schedule.days.isEmpty) continue;
      if (schedule.weeklyTimes == null) {
        hasFixedDays = true;
        continue;
      }
      times = schedule.weeklyTimes;
      if (isAvailableOn(date)) available++;
      if (isFulfilledOn(date)) done++;
    }
    return (
      progress: times == null
          ? null
          : WeekProgress(done: done, asked: min(times, available)),
      hasFixedDays: hasFixedDays,
    );
  }

  static const _minDaysWithHour = 10;

  /// La hora en que empieza la franja de dos horas en que más se cumple, de 0 a
  /// 22. Nula con menos de 10 días con hora (RF-33.1). En un empate, la que
  /// empieza con más días; después, la más temprana.
  int? get bestHour {
    final days = List.filled(24, 0);
    for (final MapEntry(key: date, value: hour) in hours.entries) {
      if (isFulfilledOn(date)) days[hour]++;
    }
    if (days.fold(0, (sum, n) => sum + n) < _minDaysWithHour) return null;
    var best = 0;
    for (var hour = 1; hour < 23; hour++) {
      final difference =
          days[hour] + days[hour + 1] - days[best] - days[best + 1];
      if (difference > 0 || (difference == 0 && days[hour] > days[best])) {
        best = hour;
      }
    }
    return best;
  }

  /// El valor que se propone hoy, o nulo (RF-29.2). La versión mínima no cuenta:
  /// no se hizo con el valor actual (S-130).
  int? raiseOffer(LocalDate today) {
    if (goal.pauseAt(today) != null) return null;
    return raiseDays(today) < Ramp.daysToRaise ? null : goal.details.nextValue;
  }

  /// Los días hechos con el valor actual, hasta los que hacen falta.
  int raiseDays(LocalDate today) {
    final since = goal.details.ramp?.since;
    if (since == null) return 0;
    final days = statuses.entries.where(
      (e) => e.value == CheckInStatus.done && e.key >= since && e.key <= today,
    );
    return min(days.length, Ramp.daysToRaise);
  }

  /// Desde cuándo cuentan los 7 días si algo cambia hoy. Lo de hoy, si ya se
  /// cumplió, fue con el valor de antes.
  LocalDate nextCountFrom(LocalDate today) =>
      isFulfilledOn(today) ? today.addDays(1) : today;

  /// Estaba programada, pero ese día no toca.
  bool isOffOn(LocalDate date) =>
      goal.isScheduledOn(date) && !isFulfilledOn(date) && _isExcused(date);

  bool _isExcused(LocalDate date) =>
      skipped.contains(date) || restDays.contains(date);

  /// Todos los días cumplidos, también si después cambió el horario (S-75).
  int get fulfilledDays => statuses.values.where((s) => s.isFulfilled).length;

  /// Días que tocaban cumplidos seguidos, desde el último «Empezar de nuevo».
  /// Hoy sin marcar no la rompe. Una meta de veces por semana cuenta semanas
  /// completas (RF-27.3). La de un hábito para dejar son los días marcados
  /// seguidos.
  int streak(LocalDate today) {
    if (goal.rhythmOn(today).isWeekly) return _weeklyStreak(today);
    var count = _isFixedOn(today) && isFulfilledOn(today) ? 1 : 0;
    for (final date in _dueBefore(today)) {
      if (!isFulfilledOn(date)) break;
      count++;
    }
    return count;
  }

  /// Se detiene donde cambió el ritmo: no mezcla semanas con días.
  int _weeklyStreak(LocalDate today) {
    final first = goal.restartedOn ?? goal.createdOn;
    var count = 0;
    for (
      var monday = today.monday;
      monday >= first.monday;
      monday = monday.addDays(-7)
    ) {
      final (:progress, :hasFixedDays) = _week(monday, first);
      if (progress != null && progress.asked > 0) {
        if (progress.isComplete) {
          count++;
        } else if (monday != today.monday) {
          break;
        }
      }
      if (hasFixedDays) break;
    }
    return count;
  }

  /// La serie más larga de todo el historial, sin mirar los reinicios (S-74).
  /// Solo de los tramos con el ritmo actual. Con [from], desde ese día.
  int bestStreak(LocalDate today, {LocalDate? from}) {
    final first = from == null || from < goal.createdOn ? goal.createdOn : from;
    if (goal.rhythmOn(today).isWeekly) return _bestWeeklyStreak(today, first);
    var best = 0;
    var count = 0;
    for (var date = first; date <= today; date = date.addDays(1)) {
      if (goal.weeklyTimesOn(date) != null) count = 0;
      if (!_isFixedOn(date)) continue;
      if (isFulfilledOn(date)) {
        count++;
        if (count > best) best = count;
      } else if (date != today) {
        count = 0;
      }
    }
    return best;
  }

  /// Cada semana es del año de su lunes, como en los meses.
  int _bestWeeklyStreak(LocalDate today, LocalDate first) {
    var best = 0;
    var count = 0;
    for (
      var monday = first == goal.createdOn
          ? first.monday
          : first.addDays(-1).monday.addDays(7);
      monday <= today;
      monday = monday.addDays(7)
    ) {
      final (:progress, :hasFixedDays) = _week(monday, goal.createdOn);
      if (hasFixedDays) count = 0;
      if (progress == null || progress.asked == 0) continue;
      if (progress.isComplete) {
        count++;
        best = max(best, count);
      } else if (monday != today.monday) {
        count = 0;
      }
    }
    return best;
  }

  /// Un día de los fijos que se pudo cumplir: los que mira la racha diaria.
  bool _isFixedOn(LocalDate date) =>
      isAvailableOn(date) && goal.weeklyTimesOn(date) == null;

  /// Los dos últimos días que tocaban pasaron sin cumplir, y hoy tampoco está
  /// marcada (S-01). Lo anterior a «Empezar de nuevo» no cuenta (S-85).
  bool needsRescue(LocalDate today) {
    if (isFulfilledOn(today) ||
        isOffOn(today) ||
        goal.details.quitting ||
        goal.rhythmOn(today).isWeekly) {
      return false;
    }
    final last = _dueBefore(today).take(2).toList();
    return last.length == 2 && !last.any(isFulfilledOn);
  }

  /// Del más reciente al más antiguo, hasta donde cambió el ritmo.
  Iterable<LocalDate> _dueBefore(LocalDate today) sync* {
    final first = goal.restartedOn ?? goal.createdOn;
    for (var date = today.addDays(-1); date >= first; date = date.addDays(-1)) {
      if (goal.weeklyTimesOn(date) != null) return;
      if (isAvailableOn(date)) yield date;
    }
  }

  @override
  List<Object?> get props => [
    goal,
    statuses,
    amounts,
    skipped,
    restDays,
    hours,
    reasons,
  ];

  @override
  bool get stringify => false;
}
