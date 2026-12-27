import 'package:mismetas/features/goals/data/goal_mapper.dart';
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
);

Schedule _schedule(Json json) =>
    Schedule(LocalDate.parse(json['effectiveFrom'] as String), {
      for (final day in json['days'] as List)
        weekdayNames.indexOf(day as String) + 1,
    });

extension Reapply on PendingOperation {
  /// Pone este cambio, todavía sin enviar, sobre la versión del servidor.
  /// [local] es la meta como la ve ahora la persona.
  Goal over(Goal server, TrackedGoal? local, DateTime now) =>
      switch (row.type) {
        'updateGoal' => _update(server),
        'deleteGoal' => server.deleted(local?.goal.deletedAt ?? now),
        'restoreGoal' => _restore(server, local, now),
        _ => server,
      };

  Goal _update(Goal server) {
    final before = server.details;
    final restartedOn = _date(payload['restartedOn']);
    final base = restartedOn == null ? server : server.restarted(restartedOn);
    final goal = base.withDetails(
      _details({
        'text': before.text,
        'dayPart': before.dayPart.wireName,
        'cue': before.cue,
        'why': before.why,
        'minimalVersion': before.minimalVersion,
        'photoId': before.photoId,
        ...payload,
      }),
    );
    if (!payload.containsKey('days')) return goal;
    final schedule = _schedule(payload);
    return goal.reschedule(schedule.days, schedule.effectiveFrom);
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
