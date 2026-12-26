import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/coach/domain/coach.dart';

extension CoachTexts on AppLocalizations {
  String coachFailure(CoachFailure failure) => switch (failure) {
    CoachFailure.offline => authOffline,
    CoachFailure.limit => coachLimit,
    CoachFailure.tooLong => goalTooLong,
    CoachFailure.unavailable => coachUnavailable,
  };
}

extension Retry on CoachFailure {
  /// Repetir lo mismo puede dar otro resultado.
  bool get canRetry =>
      this == CoachFailure.offline || this == CoachFailure.unavailable;
}
