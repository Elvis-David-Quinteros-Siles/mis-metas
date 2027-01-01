import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal_repository.dart';

extension JournalTexts on AppLocalizations {
  String moodName(Mood mood) => switch (mood) {
    Mood.radiant => moodRadiant,
    Mood.happy => moodHappy,
    Mood.calm => moodCalm,
    Mood.tired => moodTired,
    Mood.tough => moodTough,
  };

  String reasonName(SkipReason reason) => switch (reason) {
    SkipReason.noTime => reasonNoTime,
    SkipReason.tired => reasonTired,
    SkipReason.health => reasonHealth,
    SkipReason.forgot => reasonForgot,
    SkipReason.other => reasonOther,
  };

  /// Lo que se ve en una meta apartada.
  String skippedDetail(DayReason? why) => switch (why) {
    null || (reason: SkipReason.other, text: null) => skippedGoal,
    (reason: _, :final text?) => skippedBecause(
      text.replaceFirst(RegExp(r'[.\s]+$'), ''),
    ),
    (:final reason, text: null) => skippedBecause(reasonName(reason)),
  };

  String journalFailure(JournalFailure failure) => switch (failure) {
    JournalFailure.textTooLong => noteTooLong,
    JournalFailure.textMissing ||
    JournalFailure.dateNotAllowed ||
    JournalFailure.storage => notSaved,
  };
}
