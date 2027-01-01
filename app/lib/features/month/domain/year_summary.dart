import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/win.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/progress/domain/achievement.dart';

/// La serie más larga del año y su meta. Una de veces por semana cuenta semanas
/// completas.
typedef YearStreak = ({Goal goal, int length, bool inWeeks});

/// Cómo fue un año (RF-34.5). Se calcula: no se guarda.
final class YearSummary extends Equatable {
  const YearSummary._({
    required this.year,
    required this.fulfilled,
    required this.sunny,
    required this.streak,
    required this.achievements,
    required this.achieved,
  });

  /// [goals], sin las borradas, como en «Tu mes».
  factory YearSummary.of(
    List<TrackedGoal> goals,
    Iterable<Win> wins,
    Iterable<Project> projects,
    int year, {
    required LocalDate today,
  }) {
    final months = [
      for (var number = 1; number <= 12; number++)
        if (Month(year, number).dayAt(1) <= today)
          MonthSummary.of(goals, Month(year, number), today: today),
    ];
    return YearSummary._(
      year: year,
      fulfilled: months.fold(0, (sum, m) => sum + m.fulfilled),
      sunny: months.fold(0, (sum, m) => sum + m.sunnyDays.length),
      streak: _longest(goals, year, today),
      achievements: goals
          .expand(Achievement.of)
          .where((a) => a.reachedOn?.year == year)
          .length,
      achieved: [
        for (final item in achievedOf(wins, projects))
          if (item.date.year == year) item,
      ],
    );
  }

  final int year;

  /// Las veces que se cumplió una meta, como en «Tu mes».
  final int fulfilled;
  final int sunny;

  /// Nula si ninguna meta se cumplió dos veces seguidas.
  final YearStreak? streak;
  final int achievements;

  /// Lo escrito en «Lo logré» y las metas grandes terminadas ese año.
  final List<Achieved> achieved;

  int get finishedProjects => achieved.where((a) => a.project != null).length;

  bool get isEmpty => fulfilled == 0 && achieved.isEmpty;

  static YearStreak? _longest(
    List<TrackedGoal> goals,
    int year,
    LocalDate today,
  ) {
    final first = LocalDate(year, 1, 1);
    final end = LocalDate(year, 12, 31);
    final last = today < end ? today : end;
    // Para comparar semanas con días, cuenta los días que abarca (S-151).
    int span(YearStreak streak) => streak.length * (streak.inWeeks ? 7 : 1);
    YearStreak? best;
    for (final tracked in goals) {
      final streak = (
        goal: tracked.goal,
        length: tracked.bestStreak(last, from: first),
        inWeeks: tracked.goal.rhythmOn(last).isWeekly,
      );
      if (streak.length < 2) continue;
      if (best == null || span(streak) > span(best)) best = streak;
    }
    return best;
  }

  @override
  List<Object?> get props => [
    year,
    fulfilled,
    sunny,
    streak,
    achievements,
    achieved,
  ];

  @override
  bool get stringify => false;
}

/// Desde el 26 de diciembre se cuenta cómo fue; antes, cómo va (S-156).
bool isYearOver(int year, LocalDate today) => LocalDate(year, 12, 26) <= today;

/// El año cuyo resumen abre [month] en «Tu mes». En enero todavía interesa el
/// que acaba de terminar, si entonces había metas (S-156).
int yearOfMonth(
  Month month, {
  required Month first,
  required LocalDate today,
}) => month.number == 1 && month == Month.of(today) && first < month
    ? month.year - 1
    : month.year;

/// El año que se puede ofrecer [today]: del 26 de diciembre al 15 de enero
/// (RF-34.6).
int? yearInSeason(LocalDate today) => switch ((today.month, today.day)) {
  (12, >= 26) => today.year,
  (1, <= 15) => today.year - 1,
  _ => null,
};

/// El resumen que se ofrece en Hoy, una sola vez. Un año vacío no se ofrece.
YearSummary? yearToOffer(
  List<TrackedGoal> goals,
  Iterable<Win> wins,
  Iterable<Project> projects, {
  required LocalDate today,
  required int? offered,
}) {
  final year = yearInSeason(today);
  if (year == null || offered == year) return null;
  final summary = YearSummary.of(goals, wins, projects, year, today: today);
  return summary.isEmpty ? null : summary;
}
