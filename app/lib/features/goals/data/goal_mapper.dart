import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

/// De lunes a domingo.
const weekdayNames = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

/// Los valores guardados son los del esquema GraphQL.
extension EnumWireName on Enum {
  String get wireName => name.toUpperCase();
}

T enumOf<T extends Enum>(List<T> values, String wireName) =>
    values.firstWhere((v) => v.wireName == wireName);

extension GoalToData on Goal {
  GoalsCompanion toRow() => GoalsCompanion.insert(
    id: id,
    content: details.text,
    dayPart: details.dayPart.wireName,
    cue: Value(details.cue),
    why: Value(details.why),
    minimalVersion: Value(details.minimalVersion),
    photoId: Value(details.photoId),
    createdOn: '$createdOn',
    deletedAt: Value(deletedAt?.millisecondsSinceEpoch),
    restartedOn: Value(restartedOn?.toString()),
    revision: Value(revision),
  );

  /// La foto va aparte, cuando termina de subirse (S-20).
  Map<String, Object?> toCreateInput() => {
    'id': id,
    'text': details.text,
    ..._scheduleInput(schedules.single),
    'dayPart': details.dayPart.wireName,
    'cue': details.cue,
    'why': details.why,
    'minimalVersion': details.minimalVersion,
  };

  /// Solo los campos que cambiaron desde [old].
  Map<String, Object?> toUpdateInput(Goal old) {
    final before = old.details;
    final schedule = schedules
        .where((s) => !old.schedules.contains(s))
        .firstOrNull;
    return {
      'id': id,
      'baseRevision': old.revision,
      if (details.text != before.text) 'text': details.text,
      if (schedule != null) ..._scheduleInput(schedule),
      if (details.dayPart != before.dayPart)
        'dayPart': details.dayPart.wireName,
      if (details.cue != before.cue) 'cue': details.cue,
      if (details.why != before.why) 'why': details.why,
      if (details.minimalVersion != before.minimalVersion)
        'minimalVersion': details.minimalVersion,
      if (details.photoId == null && before.photoId != null) 'photoId': null,
      if (restartedOn != old.restartedOn) 'restartedOn': '$restartedOn',
    };
  }

  static Map<String, Object?> _scheduleInput(Schedule schedule) => {
    'days': [
      for (final day in everyDay)
        if (schedule.days.contains(day)) weekdayNames[day - 1],
    ],
    'effectiveFrom': '${schedule.effectiveFrom}',
  };
}

extension GoalFromData on GoalRow {
  Goal toDomain(Iterable<ScheduleRow> schedules) => Goal(
    id: id,
    details: GoalDetails(
      text: content,
      dayPart: enumOf(DayPart.values, dayPart),
      cue: cue,
      why: why,
      minimalVersion: minimalVersion,
      photoId: photoId,
    ),
    schedules: [
      for (final s in schedules)
        Schedule.ofMask(LocalDate.parse(s.effectiveFrom), s.daysMask),
    ],
    createdOn: LocalDate.parse(createdOn),
    deletedAt: deletedAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(deletedAt!),
    restartedOn: restartedOn == null ? null : LocalDate.parse(restartedOn!),
    revision: revision,
  );
}

extension StatusFromData on CheckInRow {
  CheckInStatus get domainStatus => enumOf(CheckInStatus.values, status);
}
