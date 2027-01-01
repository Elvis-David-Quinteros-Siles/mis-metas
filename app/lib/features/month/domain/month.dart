import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

/// Un mes del calendario.
final class Month extends Equatable {
  const Month(this.year, this.number);

  Month.of(LocalDate date) : this(date.year, date.month);

  final int year;

  /// De 1 a 12.
  final int number;

  int get days => next.dayAt(0).day;

  Month get next => number == 12 ? Month(year + 1, 1) : Month(year, number + 1);

  Month get previous =>
      number == 1 ? Month(year - 1, 12) : Month(year, number - 1);

  LocalDate dayAt(int day) => LocalDate(year, number, day);

  bool operator <(Month other) =>
      year < other.year || (year == other.year && number < other.number);

  @override
  List<Object?> get props => [year, number];
}

/// Qué pasó un día con una meta.
enum DayMark {
  done,
  minimal,

  /// Le tocaba y no está marcada.
  open,

  /// No le tocaba.
  free,

  /// Descanso o «Hoy no puedo».
  rest,

  /// La meta todavía no existía.
  before,
  future;

  bool get isFulfilled => this == done || this == minimal;

  bool get isDue => isFulfilled || this == open;
}

/// El recorrido de una meta en un mes.
final class GoalMonth extends Equatable {
  const GoalMonth(this.goal, this.order, this.marks, this._today);

  factory GoalMonth.of(
    TrackedGoal tracked,
    int order,
    Month month,
    LocalDate today,
  ) {
    DayMark markOn(LocalDate date) {
      if (date > today) return DayMark.future;
      if (date < tracked.goal.createdOn) return DayMark.before;
      if (tracked.isOffOn(date)) return DayMark.rest;
      if (!tracked.isDueOn(date)) return DayMark.free;
      return switch (tracked.statusOn(date)) {
        CheckInStatus.done => DayMark.done,
        CheckInStatus.minimal => DayMark.minimal,
        CheckInStatus.none => DayMark.open,
      };
    }

    return GoalMonth(tracked.goal, order, [
      for (var day = 1; day <= month.days; day++) markOn(month.dayAt(day)),
    ], Month.of(today) == month ? today.day : null);
  }

  final Goal goal;

  /// Su lugar entre todas las metas: decide el color (S-48).
  final int order;

  /// Uno por día del mes.
  final List<DayMark> marks;
  final int? _today;

  int get done => marks.where((m) => m.isFulfilled).length;

  /// Los días que le tocaba. Hoy cuenta cuando se marca (S-52).
  int get total => marks.where((m) => m.isDue).length - (_isWaiting ? 1 : 0);

  int? get percent => _percentOf(done, total);

  int get bestStreak {
    var best = 0;
    var streak = 0;
    for (final (index, mark) in marks.indexed) {
      if (mark.isFulfilled) {
        streak++;
        if (streak > best) best = streak;
      } else if (mark == DayMark.open && index + 1 != _today) {
        streak = 0;
      }
    }
    return best;
  }

  bool get _isWaiting => _today != null && marks[_today - 1] == DayMark.open;

  @override
  List<Object?> get props => [goal, order, marks, _today];
}

/// Hacia abajo, para no decir 100 si falta algo. Nulo si no tocaba nada.
int? _percentOf(int done, int total) => total == 0 ? null : 100 * done ~/ total;

/// Cómo fue un mes (RF-14).
final class MonthSummary extends Equatable {
  const MonthSummary({
    required this.month,
    required this.lastDay,
    required this.goals,
    this._whole,
  });

  /// Con [where], solo esas metas; su orden y los días de sol siguen siendo los
  /// de todas (RF-25.6).
  factory MonthSummary.of(
    List<TrackedGoal> goals,
    Month month, {
    required LocalDate today,
    bool Function(Goal goal)? where,
  }) => MonthSummary(
    month: month,
    lastDay: Month.of(today) == month ? today.day : month.days,
    goals: [
      for (final (order, tracked) in goals.indexed)
        if (tracked.goal.createdOn <= month.dayAt(month.days) &&
            (where == null || where(tracked.goal)))
          GoalMonth.of(tracked, order, month, today),
    ],
    whole: where == null ? null : MonthSummary.of(goals, month, today: today),
  );

  /// Cuántos anillos caben en la rueda (RF-14.4).
  static const _rings = 8;

  /// El mes de la primera meta. [goals] no puede estar vacía.
  static Month firstMonth(List<TrackedGoal> goals) => Month.of(
    goals.map((g) => g.goal.createdOn).reduce((a, b) => a <= b ? a : b),
  );

  final Month month;

  /// El último día que ya llegó: hoy, o el fin de un mes pasado.
  final int lastDay;
  final List<GoalMonth> goals;

  /// Nulo si ya están todas.
  final MonthSummary? _whole;

  bool get isFiltered => _whole != null;

  Iterable<GoalMonth> get onWheel => goals.take(_rings);

  int get done => goals.fold(0, (sum, g) => sum + g.done);

  int get total => goals.fold(0, (sum, g) => sum + g.total);

  int? get percent => _percentOf(done, total);

  int dueOn(int day) => goals.where((g) => g.marks[day - 1].isDue).length;

  int restingOn(int day) =>
      goals.where((g) => g.marks[day - 1] == DayMark.rest).length;

  bool get hasRests => goals.any((g) => g.marks.contains(DayMark.rest));

  int doneOn(int day) =>
      goals.where((g) => g.marks[day - 1].isFulfilled).length;

  bool isSunny(int day) =>
      _whole?.isSunny(day) ?? (dueOn(day) > 0 && doneOn(day) == dueOn(day));

  /// Los días con algo cumplido y nada pendiente.
  List<int> get sunnyDays => [
    for (var day = 1; day <= lastDay; day++)
      if (isSunny(day)) day,
  ];

  @override
  List<Object?> get props => [month, lastDay, goals, _whole];
}
