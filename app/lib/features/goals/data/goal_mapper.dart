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

GoalMeasure? measureOf(int? target, String? unit, int? minutes) =>
    switch ((target, minutes)) {
      (final target?, _) => Quantity(target, unit),
      (_, final minutes?) => Minutes(minutes),
      _ => null,
    };

/// Los tres campos van siempre juntos: así un conflicto no mezcla la cantidad
/// de un teléfono con la duración de otro (S-67).
Map<String, Object?> measureFields(GoalMeasure? measure) => {
  'target': switch (measure) {
    Quantity(:final target) => target,
    _ => null,
  },
  'unit': switch (measure) {
    Quantity(:final unit) => unit,
    _ => null,
  },
  'durationMinutes': switch (measure) {
    Minutes(:final minutes) => minutes,
    _ => null,
  },
};

extension GoalToData on Goal {
  GoalsCompanion toRow() {
    final measure = measureFields(details.measure);
    return GoalsCompanion.insert(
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
      target: Value(measure['target'] as int?),
      unit: Value(measure['unit'] as String?),
      durationMinutes: Value(measure['durationMinutes'] as int?),
      important: Value(details.important),
      areaId: Value(details.areaId),
      revision: Value(revision),
    );
  }

  /// La foto va aparte, cuando termina de subirse (S-20).
  Map<String, Object?> toCreateInput() => {
    'id': id,
    'text': details.text,
    ..._scheduleInput(schedules.single),
    'dayPart': details.dayPart.wireName,
    'cue': details.cue,
    'why': details.why,
    'minimalVersion': details.minimalVersion,
    if (details.measure != null) ...measureFields(details.measure),
    if (details.important) 'important': true,
    if (details.areaId != null) 'areaId': details.areaId,
  };

  /// Solo los campos que cambiaron desde [old].
  Map<String, Object?> toUpdateInput(Goal old, LocalDate today) {
    final before = old.details;
    final sameDays =
        schedules.length == old.schedules.length &&
        schedules.every(old.schedules.contains);
    return {
      'id': id,
      'baseRevision': old.revision,
      if (details.text != before.text) 'text': details.text,
      if (!sameDays)
        ...switch (pauseAt(today)) {
          null => _scheduleInput(schedules.last),
          GoalPause(:final from, :final until) => {
            'pause': {'from': '$from', 'until': until?.toString()},
          },
        },
      if (details.dayPart != before.dayPart)
        'dayPart': details.dayPart.wireName,
      if (details.cue != before.cue) 'cue': details.cue,
      if (details.why != before.why) 'why': details.why,
      if (details.minimalVersion != before.minimalVersion)
        'minimalVersion': details.minimalVersion,
      if (details.photoId == null && before.photoId != null) 'photoId': null,
      if (restartedOn != old.restartedOn) 'restartedOn': '$restartedOn',
      if (details.measure != before.measure) ...measureFields(details.measure),
      if (details.important != before.important) 'important': details.important,
      if (details.areaId != before.areaId) 'areaId': details.areaId,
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
      measure: measureOf(target, unit, durationMinutes),
      important: important,
      areaId: areaId,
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

extension RecordToData on DayRecord {
  CheckInsCompanion toRow({
    required String id,
    required String goalId,
    required String localDate,
    int revision = 0,
  }) => CheckInsCompanion.insert(
    id: id,
    goalId: goalId,
    localDate: localDate,
    status: status.wireName,
    skipped: Value(skipped),
    amount: Value(amount),
    target: Value(target),
    revision: Value(revision),
  );
}

extension StatusFromData on CheckInRow {
  CheckInStatus get domainStatus => enumOf(CheckInStatus.values, status);
}
