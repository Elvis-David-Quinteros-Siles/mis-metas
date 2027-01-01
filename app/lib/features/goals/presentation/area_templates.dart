import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

extension AreaTemplates on AppLocalizations {
  /// Plantillas de las seis áreas de la app, sin internet (RF-26.5). Si la
  /// persona quitó un área, sus plantillas siguen y quedan sin ella.
  List<(Area, List<GoalDraft>)> areaTemplates(List<Area> areas) => [
    for (final (index, group) in [
      [
        (templateWalk, templateWalkMinimal, DayPart.anytime),
        (templateWater, templateWaterMinimal, DayPart.morning),
        (templateStretch, templateStretchMinimal, DayPart.morning),
      ],
      [
        (templateRead, templateReadMinimal, DayPart.night),
        (templateWords, templateWordsMinimal, DayPart.morning),
        (templateCourse, templateCourseMinimal, DayPart.afternoon),
      ],
      [
        (templatePlanDay, templatePlanDayMinimal, DayPart.morning),
        (templateFocus, templateFocusMinimal, DayPart.morning),
        (templateInbox, templateInboxMinimal, DayPart.afternoon),
      ],
      [
        (templateCall, templateCallMinimal, DayPart.afternoon),
        (templateDinner, templateDinnerMinimal, DayPart.night),
        (templatePlay, templatePlayMinimal, DayPart.afternoon),
      ],
      [
        (templateTidy, templateTidyMinimal, DayPart.night),
        (templateDishes, templateDishesMinimal, DayPart.night),
        (templatePlants, templatePlantsMinimal, DayPart.morning),
      ],
      [
        (templateBreathe, templateBreatheMinimal, DayPart.anytime),
        (templateThanks, templateThanksMinimal, DayPart.night),
        (templateSleep, templateSleepMinimal, DayPart.night),
      ],
    ].indexed)
      _group(areas, Area.builtIn[index], group),
  ];

  (Area, List<GoalDraft>) _group(
    List<Area> areas,
    Area builtIn,
    List<(String, String, DayPart)> templates,
  ) {
    final own = areas.where((a) => a.id == builtIn.id).firstOrNull;
    return (
      own ?? builtIn,
      [
        for (final (text, minimal, part) in templates)
          GoalDraft(
            text: text,
            minimalVersion: minimal,
            dayPart: part,
            areaId: own?.id,
          ),
      ],
    );
  }
}
