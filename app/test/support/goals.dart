import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

LocalDate d(String text) => LocalDate.parse(text);

Goal goalOf({
  String id = 'meta-1',
  String text = 'Leer',
  DayPart dayPart = DayPart.anytime,
  Set<int> days = const {1, 2, 3, 4, 5, 6, 7},
  String createdOn = '2026-12-01',
  String? minimalVersion,
  String? cue,
  String? why,
  LocalDate? restartedOn,
}) => Goal(
  id: id,
  details: GoalDetails(
    text: text,
    dayPart: dayPart,
    cue: cue,
    why: why,
    minimalVersion: minimalVersion,
  ),
  schedules: [Schedule(d(createdOn), days)],
  createdOn: d(createdOn),
  restartedOn: restartedOn,
);
