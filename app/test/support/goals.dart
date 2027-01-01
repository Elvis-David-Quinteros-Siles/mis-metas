import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

LocalDate d(String text) => LocalDate.parse(text);

Goal goalOf({
  String id = 'meta-1',
  String text = 'Leer',
  DayPart dayPart = DayPart.anytime,
  Set<int> days = const {1, 2, 3, 4, 5, 6, 7},
  int? weeklyTimes,
  String createdOn = '2026-12-01',
  String? minimalVersion,
  String? cue,
  String? why,
  LocalDate? restartedOn,
  GoalMeasure? measure,
  bool important = false,
  String? areaId,
  bool quitting = false,
  Ramp? ramp,
}) => Goal(
  id: id,
  details: GoalDetails(
    text: text,
    dayPart: dayPart,
    cue: cue,
    why: why,
    minimalVersion: minimalVersion,
    measure: measure,
    important: important,
    areaId: areaId,
    quitting: quitting,
    ramp: ramp,
  ),
  schedules: [Schedule(d(createdOn), days, weeklyTimes)],
  createdOn: d(createdOn),
  restartedOn: restartedOn,
);
