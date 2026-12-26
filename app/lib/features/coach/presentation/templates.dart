import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

extension Templates on AppLocalizations {
  /// Metas que sirven a casi cualquiera, sin internet ni IA (RF-02.3).
  List<GoalDraft> templates(DayPart part) {
    final cue = switch (part) {
      DayPart.morning => templateCueMorning,
      DayPart.afternoon => templateCueAfternoon,
      DayPart.night => templateCueNight,
      DayPart.anytime => templateCueAnytime,
    };
    return [
      for (final (text, minimal) in [
        (templateWalk, templateWalkMinimal),
        (templateRead, templateReadMinimal),
        (templateWater, templateWaterMinimal),
      ])
        GoalDraft(text: text, dayPart: part, cue: cue, minimalVersion: minimal),
    ];
  }
}
