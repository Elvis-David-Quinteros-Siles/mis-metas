import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/month/domain/month.dart';

/// Un mes junto al anterior (RF-33.3). Solo números: la app no los juzga.
final class MonthComparison extends Equatable {
  const MonthComparison._({
    required this.fulfilled,
    required this.fulfilledBefore,
    required this.sunny,
    required this.sunnyBefore,
    required this.untilDay,
  });

  /// Nulo si el mes anterior todavía no había ninguna meta. Con [where], solo
  /// esas metas, como en «Tu mes».
  static MonthComparison? of(
    List<TrackedGoal> goals,
    Month month, {
    required LocalDate today,
    bool Function(Goal goal)? where,
  }) {
    final isRunning = Month.of(today) == month;
    final previous = month.previous;
    final lastBefore = isRunning
        ? min(today.day, previous.days)
        : previous.days;
    final existed = goals.any(
      (g) =>
          g.goal.createdOn <= previous.dayAt(lastBefore) &&
          (where == null || where(g.goal)),
    );
    if (!existed) return null;
    final now = MonthSummary.of(goals, month, today: today, where: where);
    final before = MonthSummary.of(goals, previous, today: today, where: where);
    return MonthComparison._(
      fulfilled: now.fulfilled,
      fulfilledBefore: before.fulfilledUntil(lastBefore),
      sunny: now.sunnyDays.length,
      sunnyBefore: before.sunnyDays.where((day) => day <= lastBefore).length,
      untilDay: isRunning ? lastBefore : null,
    );
  }

  final int fulfilled;
  final int fulfilledBefore;
  final int sunny;
  final int sunnyBefore;

  /// Hasta qué día se miró el mes anterior. Nulo si se miró entero.
  final int? untilDay;

  @override
  List<Object?> get props => [
    fulfilled,
    fulfilledBefore,
    sunny,
    sunnyBefore,
    untilDay,
  ];
}

/// Lo que reúne la revisión de un mes (RF-33.5).
final class MonthReviewSummary extends Equatable {
  const MonthReviewSummary._({
    required this.month,
    required this.steadiest,
    required this.moods,
    required this.notes,
  });

  factory MonthReviewSummary.of(
    List<TrackedGoal> goals,
    List<DayNote> notes,
    Month month, {
    required LocalDate today,
  }) {
    final own = [
      for (final note in notes)
        if (Month.of(note.date) == month) note,
    ]..sort((a, b) => a.date.compareTo(b.date));
    final summary = MonthSummary.of(goals, month, today: today);
    return MonthReviewSummary._(
      month: summary,
      steadiest: _steadiest(summary.goals),
      moods: {
        for (final mood in Mood.values)
          if (own.where((n) => n.mood == mood).length case final count
              when count > 0)
            mood: count,
      },
      notes: [
        for (final note in own)
          if (note.text.isNotEmpty) note,
      ],
    );
  }

  /// Con menos, un 100 % diría muy poco (S-142).
  static const _minAsked = 4;

  final MonthSummary month;

  /// La meta más constante: la de mayor porcentaje. Nula si ninguna tuvo
  /// bastantes días.
  final Goal? steadiest;

  /// Cuántos días tuvo cada ánimo, en el orden de [Mood].
  final Map<Mood, int> moods;

  /// Las que tienen texto, de la primera a la última.
  final List<DayNote> notes;

  static Goal? _steadiest(List<GoalMonth> goals) {
    GoalMonth? best;
    for (final goal in goals) {
      final percent = goal.percent ?? 0;
      if (percent == 0 || goal.total < _minAsked) continue;
      final current = best?.percent ?? 0;
      if (percent > current || (percent == current && goal.done > best!.done)) {
        best = goal;
      }
    }
    return best?.goal;
  }

  @override
  List<Object?> get props => [month, steadiest, moods, notes];

  @override
  bool get stringify => false;
}

/// Los primeros 7 días de cada mes (RF-33.6).
bool isReviewTime(LocalDate today) => today.day <= 7;

/// El mes cuya revisión se ofrece en Hoy: los primeros 7 días del siguiente, una
/// sola vez (RF-33.6). Un mes vacío no se ofrece.
Month? reviewToOffer(
  List<TrackedGoal> goals,
  List<DayNote> notes, {
  required LocalDate today,
  required Month? offered,
}) {
  final month = Month.of(today).previous;
  if (!isReviewTime(today) || offered == month) return null;
  final hasSomething =
      notes.any((n) => !n.isEmpty && Month.of(n.date) == month) ||
      goals.any(
        (g) => g.statuses.entries.any(
          (e) => e.value.isFulfilled && Month.of(e.key) == month,
        ),
      );
  return hasSomething ? month : null;
}
