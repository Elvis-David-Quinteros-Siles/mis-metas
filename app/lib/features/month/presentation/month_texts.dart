import 'package:intl/intl.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/month/domain/month.dart';

extension MonthTexts on AppLocalizations {
  /// «Diciembre 2026».
  String monthName(Month month) => toBeginningOfSentenceCase(
    '${DateFormat.MMMM(localeName).format(month.dayAt(1).midnight)} '
    '${month.year}',
  );

  /// «diciembre».
  String monthOnly(Month month) =>
      DateFormat.MMMM(localeName).format(month.dayAt(1).midnight);

  String dayMark(DayMark mark) => switch (mark) {
    DayMark.done => markDone,
    DayMark.minimal => minimalVersion,
    DayMark.open || DayMark.neutral => markOpen,
    DayMark.free => markFree,
    DayMark.rest => markRest,
    DayMark.before => markBefore,
    DayMark.future => markFuture,
  };
}
