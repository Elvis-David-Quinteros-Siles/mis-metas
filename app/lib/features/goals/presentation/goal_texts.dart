import 'package:intl/intl.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';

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
    GoalFailure.whyTooLong ||
    GoalFailure.minimalVersionTooLong => goalTooLong,
    GoalFailure.targetNotAllowed => targetNotAllowed,
    GoalFailure.unitTooLong => unitTooLong,
    GoalFailure.minutesNotAllowed => minutesNotAllowed,
    GoalFailure.photoUnusable => photoUnusable,
    GoalFailure.noDays => goalNoDays,
    GoalFailure.dateNotAllowed ||
    GoalFailure.notFound ||
    GoalFailure.storage => notSaved,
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
}
