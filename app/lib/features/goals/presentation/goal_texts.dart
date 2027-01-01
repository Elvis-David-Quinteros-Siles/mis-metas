import 'package:intl/intl.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

extension GoalTexts on AppLocalizations {
  String dayPart(DayPart part) => switch (part) {
    DayPart.morning => morning,
    DayPart.afternoon => afternoon,
    DayPart.night => night,
    DayPart.anytime => anytime,
  };

  String goalFailure(GoalFailure failure) => switch (failure) {
    GoalFailure.textRequired => goalTextRequired,
    GoalFailure.textTooLong ||
    GoalFailure.cueTooLong ||
    GoalFailure.reasonTooLong ||
    GoalFailure.whyTooLong ||
    GoalFailure.minimalVersionTooLong => goalTooLong,
    GoalFailure.targetNotAllowed => targetNotAllowed,
    GoalFailure.unitTooLong => unitTooLong,
    GoalFailure.minutesNotAllowed => minutesNotAllowed,
    GoalFailure.photoUnusable => photoUnusable,
    GoalFailure.noDays => goalNoDays,
    GoalFailure.rampNotAllowed => rampNotAllowed,
    GoalFailure.weeklyTimesNotAllowed ||
    GoalFailure.dateNotAllowed ||
    GoalFailure.notFound ||
    GoalFailure.storage => notSaved,
  };

  /// «5 de 8 vasos».
  String amountText(int amount, int target, GoalMeasure? measure) =>
      switch (measure) {
        Quantity(:final unit?) => amountOfUnit(amount, target, unit),
        _ => amountOf(amount, target),
      };

  /// «de 8 vasos».
  String targetText(int target, GoalMeasure? measure) => switch (measure) {
    Quantity(:final unit?) => targetUnit(target, unit),
    _ => ofTotal(target),
  };

  /// «8 vasos al día» o «20 minutos».
  String measureText(GoalMeasure measure) => switch (measure) {
    Quantity(:final target, :final unit?) => perDay(target, unit),
    Quantity(:final target) => perDayTimes(target),
    Minutes(:final minutes) => minutesText(minutes),
  };

  /// «20 minutos», «8 vasos» u «8».
  String valueText(GoalMeasure measure) => switch (measure) {
    Quantity(:final target, :final unit?) => valueOfUnit(target, unit),
    Quantity(:final target) => '$target',
    Minutes(:final minutes) => minutesText(minutes),
  };

  /// «3 veces por semana» o los días.
  String rhythmText(Rhythm rhythm) => switch (rhythm.weeklyTimes) {
    null => daysSummary(rhythm.days),
    final times => weeklyTimes(times),
  };

  /// «5 días seguidos» o «2 semanas seguidas». Nulo si no dice nada nuevo.
  String? streakText(TrackedGoal goal, LocalDate today) => switch (goal.streak(
    today,
  )) {
    < 2 => null,
    _ when goal.goal.details.quitting => null,
    final weeks when goal.goal.rhythmOn(today).isWeekly => weeksStreak(weeks),
    final days => streak(days),
  };

  /// «Todos los días» o «Lun, mié».
  String daysSummary(Set<int> days) {
    if (days.length == everyDay.length) return allDays;
    final names = [
      for (final day in days.toList()..sort())
        DateFormat.E(localeName).format(DateTime(2026, 12, 6 + day)),
    ].join(', ');
    return toBeginningOfSentenceCase(names, localeName);
  }

  /// De 1 (lunes) a 7 (domingo). El 7 de diciembre de 2026 es lunes.
  String weekdayInitial(int weekday) =>
      DateFormat('EEEEE', localeName).format(DateTime(2026, 12, 6 + weekday));

  String weekdayName(int weekday) =>
      DateFormat.EEEE(localeName).format(DateTime(2026, 12, 6 + weekday));

  String pauseText(GoalPause pause, LocalDate today) => switch (pause.until) {
    final until? => pausedUntil(longDate(until, today)),
    null when pause.from > today => pausedFromTomorrow,
    null => pausedNoDate,
  };

  /// Con el año solo si no es evidente.
  String longDate(LocalDate date, LocalDate today) =>
      (today.daysUntil(date).abs() < 300
              ? DateFormat.MMMMd(localeName)
              : DateFormat.yMMMMd(localeName))
          .format(date.midnight);

  /// «8 de julio de 2026».
  String dateWithYear(LocalDate date) =>
      DateFormat.yMMMMd(localeName).format(date.midnight);

  /// «De 7 a 9 de la mañana»: las dos horas que empiezan en [hour].
  String bestHours(int hour) {
    final end = hour + 2;
    int onClock(int hour) => (hour + 11) % 12 + 1;
    final (from, to) = (_partOfDay(hour), _partOfDay(end));
    return from == to
        ? hoursSame(onClock(hour), onClock(end), from)
        : hoursTwo(onClock(hour), from, onClock(end), to);
  }

  String _partOfDay(int hour) => switch (hour) {
    0 || >= 19 => atNight,
    < 6 => atDawn,
    < 12 => inMorning,
    12 => atNoon,
    _ => inAfternoon,
  };

  /// «lunes 11 de enero».
  String weekdayDate(LocalDate date) =>
      DateFormat("EEEE d 'de' MMMM", localeName).format(date.midnight);
}
