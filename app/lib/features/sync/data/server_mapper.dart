import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/sync/data/pending_operation.dart';
import 'package:mismetas/features/sync/data/sync_api.dart';

Goal goalOfJson(Json json) => Goal(
  id: json['id'] as String,
  details: _details(json),
  schedules: [
    for (final schedule in (json['schedules'] as List).cast<Json>())
      _schedule(schedule),
  ]..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom)),
  createdOn: LocalDate.parse(json['createdOn'] as String),
  deletedAt: switch (json['deletedAt']) {
    final String at => DateTime.parse(at).toLocal(),
    _ => null,
  },
  restartedOn: _date(json['restartedOn']),
  revision: json['revision'] as int,
);

LocalDate? _date(Object? json) =>
    json == null ? null : LocalDate.parse(json as String);

GoalDetails _details(Json json) => GoalDetails(
  text: json['text'] as String,
  dayPart: enumOf(DayPart.values, json['dayPart'] as String),
  cue: json['cue'] as String?,
  why: json['why'] as String?,
  minimalVersion: json['minimalVersion'] as String?,
  photoId: json['photoId'] as String?,
  measure: measureOf(
    json['target'] as int?,
    json['unit'] as String?,
    json['durationMinutes'] as int?,
  ),
  important: json['important'] as bool,
  areaId: json['areaId'] as String?,
  quitting: json['quitting'] as bool,
  ramp: switch (json['ramp']) {
    final Json ramp => rampOf(
      ramp['to'] as int,
      ramp['by'] as int,
      ramp['since'] as String,
    ),
    _ => null,
  },
);

Schedule _schedule(Json json) =>
    Schedule(LocalDate.parse(json['effectiveFrom'] as String), {
      for (final day in json['days'] as List)
        weekdayNames.indexOf(day as String) + 1,
    }, json['weeklyTimes'] as int?);

DayRecord recordOfJson(Json json) => DayRecord(
  status: enumOf(CheckInStatus.values, json['status'] as String),
  skipped: json['skipped'] as bool,
  amount: json['amount'] as int,
  target: json['target'] as int?,
  reason: reasonOf(json['reason'] as String?, json['reasonText'] as String?),
  hour: json['doneHour'] as int?,
);

extension Reapply on PendingOperation {
  /// Pone este cambio, todavía sin enviar, sobre la versión del servidor.
  /// [local] es la meta como la ve ahora la persona.
  Goal over(Goal server, TrackedGoal? local, DateTime now) =>
      switch (row.type) {
        'updateGoal' => _update(server, LocalDate.of(now)),
        'deleteGoal' => server.deleted(local?.goal.deletedAt ?? now),
        'restoreGoal' => _restore(server, local, now),
        _ => server,
      };

  /// Lo mismo con el registro de un día. [goalTarget] es la cantidad que tiene
  /// ahora la meta.
  DayRecord overDay(DayRecord server, int? goalTarget, LocalDate today) {
    final isPast = LocalDate.parse(payload['localDate'] as String) < today;
    final target = isPast ? server.target ?? goalTarget : goalTarget;
    final hour = payload['doneHour'] as int?;
    if (isAmount) {
      return target == null
          ? server
          : server.add(payload['delta'] as int, target, hour: hour);
    }
    return server.mark(
      enumOf(CheckInStatus.values, payload['status'] as String),
      // Un cambio guardado por la versión 8 no lo lleva.
      skipped: payload['skipped'] as bool? ?? false,
      target: target,
      reason: reasonOf(
        payload['reason'] as String?,
        payload['reasonText'] as String?,
      ),
      hour: hour,
    );
  }

  Goal _update(Goal server, LocalDate today) {
    final before = server.details;
    final restartedOn = _date(payload['restartedOn']);
    final base = restartedOn == null ? server : server.restarted(restartedOn);
    final details = _details({
      'text': before.text,
      'dayPart': before.dayPart.wireName,
      'cue': before.cue,
      'why': before.why,
      'minimalVersion': before.minimalVersion,
      'photoId': before.photoId,
      ...measureFields(before.measure),
      'important': before.important,
      'areaId': before.areaId,
      'quitting': before.quitting,
      ...payload,
    });
    // El servidor aplica la misma regla: una subida que ya no cabe se quita.
    final ramp = payload.containsKey('ramp') ? details.ramp : before.ramp;
    final isSameKind =
        details.measure.runtimeType == before.measure.runtimeType;
    final goal = base.withDetails(
      details.withRamp(
        ramp != null &&
                ramp.fits(details.measure) &&
                (isSameKind || payload.containsKey('ramp'))
            ? ramp
            : null,
      ),
    );
    if (payload['pause'] case final Json pause) {
      return goal.paused(
        GoalPause(
          LocalDate.parse(pause['from'] as String),
          _date(pause['until']),
        ),
      );
    }
    if (!payload.containsKey('days')) return goal;
    final schedule = _schedule(payload);
    return goal.reschedule(
      schedule.rhythm,
      schedule.effectiveFrom,
      today: today,
    );
  }

  static Goal _restore(Goal server, TrackedGoal? local, DateTime now) {
    final deletedAt = server.deletedAt;
    if (deletedAt == null) return server;
    final deletedOn = LocalDate.of(deletedAt);
    return server.restored(
      deletedOn: deletedOn,
      fulfilledThatDay: local?.isFulfilledOn(deletedOn) ?? false,
      today: LocalDate.of(now),
    );
  }
}
