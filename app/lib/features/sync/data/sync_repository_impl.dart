import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/network.dart';
import 'package:mismetas/core/photo_files.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/data/session_manager.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/data/goal_store.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/data/journal_store.dart';
import 'package:mismetas/features/planner/data/planner_store.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/reminders/data/reminders_repository_impl.dart';
import 'package:mismetas/features/sync/data/pending_operation.dart';
import 'package:mismetas/features/sync/data/server_mapper.dart';
import 'package:mismetas/features/sync/data/sync_api.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl(
    this._db,
    this._api,
    this._files, {
    required this._online,
    required this._timeZone,
    required this._newId,
    required this._now,
  }) : _goals = GoalStore(_db),
       _planner = PlannerStore(_db),
       _journal = JournalStore(_db);

  final AppDatabase _db;
  final SyncApi _api;
  final PhotoFiles _files;
  final Stream<bool> _online;
  final Future<String> Function() _timeZone;
  final String Function() _newId;
  final DateTime Function() _now;
  final GoalStore _goals;
  final PlannerStore _planner;
  final JournalStore _journal;

  @override
  Stream<PendingChanges> watchPending() {
    return _db
        .customSelect(
          'select count(*) as total, coalesce(sum(rejected), 0) as rejected '
          'from (select rejected from pending_operations '
          'union all select rejected from pending_photos)',
          readsFrom: {_db.pendingOperations, _db.pendingPhotos},
        )
        .map(
          (row) => PendingChanges(
            waiting: row.read<int>('total') - row.read<int>('rejected'),
            rejected: row.read<int>('rejected'),
          ),
        )
        .watchSingle()
        .distinct();
  }

  @override
  Stream<void> get reconnected {
    var wasOnline = true;
    return _online
        .where((isOnline) {
          final isBack = isOnline && !wasOnline;
          wasOnline = isOnline;
          return isBack;
        })
        .map((_) {});
  }

  @override
  Future<Result<void, SyncFailure>> sendTimeZone() => _attempt(() async {
    final owner = await _db.readState(StateKey.owner);
    final String zone;
    try {
      zone = await _timeZone();
      if (zone == await _db.readState(StateKey.timeZone)) return;
      await _api.updateTimeZone(zone);
    } on DioException {
      rethrow;
    } on Exception {
      return; // Una zona desconocida no detiene lo demás.
    }
    await _db.transaction(() async {
      if (await _db.readState(StateKey.owner) != owner) return;
      await _db.writeState(StateKey.timeZone, zone);
    });
  });

  @override
  Future<Result<SendOutcome, SyncFailure>> sendNext() => _attempt(() async {
    final operation = await _next();
    if (operation == null) return _uploadNext();
    final OperationAnswer answer;
    try {
      answer = await _api.send(operation);
    } on GraphQlException catch (e) {
      if (!e.isBadRequest) rethrow;
      await _reject(operation);
      return SendOutcome.sent;
    }
    return _db.transaction(() => _apply(operation, answer));
  });

  /// Sube una foto y deja en la cola el cambio que la pone en su meta (S-20).
  Future<SendOutcome> _uploadNext() async {
    final blocked = {for (final o in await _pending()) o.goalId};
    final photo =
        (await (_db.select(
              _db.pendingPhotos,
            )..where((p) => p.rejected.not())).get())
            .where((p) => !blocked.contains(p.goalId))
            .firstOrNull;
    if (photo == null) return SendOutcome.nothingLeft;
    final content = await _files.read(photo.photoId);
    if (content == null) {
      // El archivo ya no está: vale lo que tenga la cuenta.
      await _db.transaction(() async {
        await _db.delete(_db.pendingPhotos).delete(photo);
        await _db.forgetRevision();
      });
      return SendOutcome.sent;
    }
    final String uploaded;
    try {
      uploaded = await _api.upload(content);
    } on DioException catch (e) {
      if (!const {413, 415}.contains(e.response?.statusCode)) rethrow;
      await (_db.update(_db.pendingPhotos)..whereSamePrimaryKey(photo)).write(
        const PendingPhotosCompanion(rejected: Value(true)),
      );
      return SendOutcome.sent;
    }
    await _db.transaction(() async {
      final current = await (_db.select(
        _db.pendingPhotos,
      )..whereSamePrimaryKey(photo)).getSingleOrNull();
      // Mientras subía se cambió, se quitó o se cerró la sesión.
      if (current?.photoId != photo.photoId) return;
      final goal = (await _goals.find(photo.goalId))?.$1.goal;
      await _db.delete(_db.pendingPhotos).delete(photo);
      if (goal == null) return;
      await _files.write(uploaded, content);
      await _goals.save(goal.withDetails(goal.details.withPhoto(uploaded)));
      await _db
          .into(_db.pendingOperations)
          .insert(
            PendingOperationsCompanion.insert(
              operationId: _newId(),
              type: 'updateGoal',
              entityId: goal.id,
              payload: jsonEncode({
                'id': goal.id,
                'baseRevision': goal.revision,
                'photoId': uploaded,
              }),
            ),
          );
    });
    return SendOutcome.sent;
  }

  @override
  Future<Result<bool, SyncFailure>> receive() => _attempt(() async {
    final owner = await _db.readState(StateKey.owner);
    if (owner == null) return false;
    final since = await _db.readState(StateKey.revision);
    final page = await _api.changes(int.parse(since ?? '0'));
    return _db.transaction(() async {
      // Si mientras tanto cambió la cuenta o se empezó de nuevo, no sirve.
      if (await _db.readState(StateKey.owner) != owner ||
          await _db.readState(StateKey.revision) != since) {
        return false;
      }
      await _saveGoals((page['goals'] as List).cast<Json>());
      final checkIns = (page['checkIns'] as List).cast<Json>();
      await _saveCheckIns(checkIns);
      await _saveRestDays((page['restDays'] as List).cast<Json>());
      await _saveAreas((page['areas'] as List).cast<Json>());
      for (final kind in PlannerKind.values) {
        await _savePlanned(kind, (page[kind.changes] as List).cast<Json>());
      }
      await _saveNotes((page['dayNotes'] as List).cast<Json>());
      await _saveReviews((page['monthReviews'] as List).cast<Json>());
      await _saveLetters((page['letters'] as List).cast<Json>());
      await _saveWins((page['wins'] as List).cast<Json>());
      await _saveChallenges((page['challenges'] as List).cast<Json>());
      await _saveRewards((page['rewards'] as List).cast<Json>());
      // Se celebra al marcar en este teléfono, no lo que llega de otro (S-92).
      if (checkIns.isNotEmpty) await _db.markReachedCelebrated();
      if (page['garden'] case {'purgedDays': final int days}) {
        await _db.writeState(StateKey.purgedDays, '$days');
      }
      if (page['reminders'] case final Json json) await _saveReminders(json);
      await _remove((page['purgedGoalIds'] as List).cast<String>());
      await _db.writeState(StateKey.revision, '${page['nextRevision']}');
      return page['hasMore'] as bool;
    });
  });

  @override
  Stream<bool> watchFirstDownload() => _db
      .watchState(StateKey.revision)
      .map((revision) => revision == null)
      .distinct();

  @override
  Future<void> discardRejected() => _db.transaction(() async {
    final rejected = (await _pending()).where((o) => o.row.rejected).toList();
    for (final operation in rejected) {
      await _db.delete(_db.pendingOperations).delete(operation.row);
    }
    await _remove([
      for (final o in rejected)
        if (o.isCreation) o.goalId!,
    ]);
    if (rejected.any((o) => o.isReminders)) {
      await _db.delete(_db.reminderRows).go();
    }
    await _forgetPlanned(rejected);
    for (final o in rejected) {
      if (o.isNote) await _journal.deleteNote(o.row.entityId);
      if (o.isReview) await _journal.deleteReview(o.row.entityId);
      if (o.isLetter) await _journal.deleteLetter(o.row.entityId);
      if (o.isWin) await _journal.deleteWin(o.row.entityId);
    }
    // Áreas que el servidor nunca recibió: las metas que las usan van sin área.
    final rejectedAreas = [
      for (final o in rejected)
        if (o.isArea) o.row.entityId,
    ];
    final lostAreas = {
      for (final row in await (_db.select(
        _db.areas,
      )..where((a) => a.id.isIn(rejectedAreas) & a.revision.equals(0))).get())
        row.id,
    }.difference({for (final area in Area.builtIn) area.id});
    // Los registros y descansos que sí estén en la cuenta volverán a llegar.
    await _db.batch((batch) {
      for (final o in rejected.where((o) => o.isCheckIn)) {
        batch.deleteWhere(
          _db.checkIns,
          (c) => _isDay(c, o.goalId!, o.payload['localDate'] as String),
        );
      }
      for (final o in rejected.where((o) => o.isRestDay)) {
        batch.deleteWhere(
          _db.restDays,
          (r) => r.localDate.equals(o.row.entityId),
        );
      }
      for (final o in rejected.where((o) => o.isArea)) {
        batch.deleteWhere(_db.areas, (a) => a.id.equals(o.row.entityId));
      }
      for (final o in rejected.where((o) => o.isReward)) {
        batch.deleteWhere(_db.rewards, (r) => r.id.equals(o.row.entityId));
      }
      for (final o in rejected.where((o) => o.isChallengeStart)) {
        batch
          ..deleteWhere(_db.challenges, (c) => c.id.equals(o.row.entityId))
          ..deleteWhere(
            _db.rewards,
            (r) => r.challengeId.equals(o.row.entityId),
          );
      }
    });
    for (final o in await _pending()) {
      if (!lostAreas.contains(o.areaId)) continue;
      await _change(
        o,
        PendingOperationsCompanion(
          payload: Value(jsonEncode({...o.payload, 'areaId': null})),
        ),
      );
    }
    await (_db.delete(_db.pendingPhotos)..where((p) => p.rejected)).go();
    await _db.forgetRevision();
  });

  /// Quita metas con todo lo suyo, también lo que faltaba enviar.
  Future<void> _remove(List<String> goalIds) async {
    if (goalIds.isEmpty) return;
    for (final o in await _pending()) {
      if (goalIds.contains(o.goalId)) {
        await _db.delete(_db.pendingOperations).delete(o.row);
      }
    }
    await (_db.delete(
      _db.pendingPhotos,
    )..where((p) => p.goalId.isIn(goalIds))).go();
    await (_db.delete(_db.checkIns)..where((c) => c.goalId.isIn(goalIds))).go();
    await (_db.delete(
      _db.challenges,
    )..where((c) => c.goalId.isIn(goalIds))).go();
    await (_db.delete(_db.rewards)..where((r) => r.goalId.isIn(goalIds))).go();
    await (_db.delete(
      _db.celebrations,
    )..where((c) => c.goalId.isIn(goalIds))).go();
    await (_db.delete(_db.goals)..where((g) => g.id.isIn(goalIds))).go();
  }

  static Expression<bool> _isDay($CheckInsTable c, String goalId, String day) =>
      c.goalId.equals(goalId) & c.localDate.equals(day);

  @override
  Future<void> retryRejected() => _db.transaction(() async {
    for (final o in (await _pending()).where((o) => o.row.rejected)) {
      final photoId = o.photoId;
      if (photoId == null) continue;
      // El servidor borra a las 24 h una foto sin meta: se sube otra vez.
      await _db.delete(_db.pendingOperations).delete(o.row);
      await _db
          .into(_db.pendingPhotos)
          .insert(
            PendingPhotosCompanion.insert(goalId: o.goalId!, photoId: photoId),
            mode: InsertMode.insertOrIgnore,
          );
    }
    await _db
        .update(_db.pendingOperations)
        .write(const PendingOperationsCompanion(rejected: Value(false)));
    await _db
        .update(_db.pendingPhotos)
        .write(const PendingPhotosCompanion(rejected: Value(false)));
  });

  /// La más antigua que no espera detrás de un cambio rechazado de lo mismo.
  Future<PendingOperation?> _next() async {
    final operations = await _pending();
    final blocked = {
      for (final o in operations)
        if (o.row.rejected) o.subject,
    };
    for (final o in operations) {
      if (blocked.contains(o.subject)) continue;
      if (!blocked.contains(o.areaId)) return o;
      // Espera a su área, y lo que sigue de esa meta también.
      blocked.add(o.subject);
    }
    return null;
  }

  Future<List<PendingOperation>> _pending() =>
      (_db.select(_db.pendingOperations)
            ..orderBy([(o) => OrderingTerm(expression: o.sequence)]))
          .map(PendingOperation.new)
          .get();

  Future<SendOutcome> _apply(
    PendingOperation operation,
    OperationAnswer answer,
  ) async {
    final row = await (_db.select(
      _db.pendingOperations,
    )..whereSamePrimaryKey(operation.row)).getSingleOrNull();
    // Se cerró la sesión mientras se esperaba la respuesta.
    if (row?.operationId != operation.row.operationId) return SendOutcome.sent;
    switch (answer.error) {
      case 'CONFLICT' when operation.isNote:
        await _keepBoth(answer.note!);
      case 'CONFLICT' when !operation.isCreation && !operation.isLetter:
        // Un conflicto no se guarda como aplicado (S-15).
        await _change(
          operation,
          PendingOperationsCompanion(operationId: Value(_newId())),
        );
        await _saveGoals([answer.goal!]);
        return SendOutcome.conflict;
      // Crear una meta o una carta que ya existe es haberla creado (S-27). Si la meta ya
      // fue eliminada, el cambio se descarta sin molestar (S-17).
      case null || 'CONFLICT' || 'NOT_FOUND':
        await _db.delete(_db.pendingOperations).delete(operation.row);
        if (answer.goal case final goal?) await _saveGoals([goal]);
        if (answer.checkIn case final checkIn?) await _saveCheckIns([checkIn]);
        if (answer.restDay case final restDay?) await _saveRestDays([restDay]);
        if (answer.area case final area?) await _saveAreas([area]);
        if ((operation.planned, answer.planned) case (
          final kind?,
          final planned?,
        )) {
          await _savePlanned(kind, [planned]);
        }
        if (answer.note case final note?) await _noteSent(operation, note);
        if (answer.review case final review?) await _saveReviews([review]);
        if (answer.letter case final letter?) await _saveLetters([letter]);
        if (answer.win case final win?) await _saveWins([win]);
        if (answer.challenge case final challenge?) {
          if (operation.isChallengeStart) {
            await _adoptChallenge(operation.row.entityId, challenge);
          }
          await _saveChallenges([challenge]);
        }
        if (answer.reward case final reward?) await _saveRewards([reward]);
        if (answer.reminders case final json?) await _saveReminders(json);
      default:
        await _reject(operation);
    }
    return SendOutcome.sent;
  }

  Future<void> _reject(PendingOperation operation) => _change(
    operation,
    const PendingOperationsCompanion(rejected: Value(true)),
  );

  /// Guarda las metas del servidor sin perder los cambios que faltan enviar, y
  /// actualiza la revisión de origen de esos cambios (S-14).
  Future<void> _saveGoals(List<Json> goals) async {
    final pending = await _pending();
    final photos = {
      for (final p in await _db.select(_db.pendingPhotos).get())
        p.goalId: p.photoId,
    };
    for (final json in goals) {
      var server = goalOfJson(json);
      if (photos[server.id] case final photo?) {
        server = server.withDetails(server.details.withPhoto(photo));
      }
      final own = pending
          .where((o) => o.goalId == server.id && o.isGoal)
          .toList();
      if (own.isEmpty) {
        await _goals.save(server);
        continue;
      }
      final local = (await _goals.find(server.id))?.$1;
      await _goals.save(
        own.fold(server, (goal, o) => o.over(goal, local, _now())),
      );
      for (final o in own.where((o) => o.payload.containsKey('baseRevision'))) {
        await _change(
          o,
          PendingOperationsCompanion(
            payload: Value(
              jsonEncode({...o.payload, 'baseRevision': server.revision}),
            ),
          ),
        );
      }
    }
  }

  /// Adopta el id del servidor (S-13) y pone encima lo que falta enviar de ese
  /// día: lo sumado aquí se junta con lo recibido (RF-20.5).
  Future<void> _saveCheckIns(List<Json> checkIns) async {
    final pending = (await _pending()).where((o) => o.isCheckIn).toList();
    final targets = {
      for (final goal in await _db.select(_db.goals).get())
        goal.id: goal.target,
    };
    final today = LocalDate.of(_now());
    await _db.batch((batch) {
      for (final json in checkIns) {
        final goalId = json['goalId'] as String;
        final date = json['localDate'] as String;
        final record = pending
            .where((o) => o.goalId == goalId && o.payload['localDate'] == date)
            .fold(
              recordOfJson(json),
              (record, o) => o.overDay(record, targets[goalId], today),
            );
        batch
          ..deleteWhere(_db.checkIns, (c) => _isDay(c, goalId, date))
          ..insert(
            _db.checkIns,
            record.toRow(
              id: json['id'] as String,
              goalId: goalId,
              localDate: date,
              revision: json['revision'] as int,
            ),
          );
      }
    });
  }

  /// Si falta enviar un cambio de ese día, vale el de este teléfono.
  Future<void> _saveRestDays(List<Json> restDays) async {
    final pending = {
      for (final o in await _pending())
        if (o.isRestDay) o.row.entityId: o.payload,
    };
    await _db.batch(
      (batch) => batch.insertAllOnConflictUpdate(_db.restDays, [
        for (final json in restDays)
          RestDaysCompanion.insert(
            localDate: json['localDate'] as String,
            resting: (pending[json['localDate']] ?? json)['resting'] as bool,
            revision: Value(json['revision'] as int),
          ),
      ]),
    );
  }

  /// Si falta enviar un cambio de esa área, vale el de este teléfono.
  Future<void> _saveAreas(List<Json> areas) async {
    final pending = {
      for (final o in await _pending())
        if (o.isArea) o.row.entityId: o.payload,
    };
    await _db.batch(
      (batch) => batch.insertAllOnConflictUpdate(_db.areas, [
        for (final json in areas)
          if (pending[json['id']] ?? json case final current)
            AreasCompanion.insert(
              id: json['id'] as String,
              name: current['name'] as String,
              style: current['style'] as int,
              removed: Value(current['removed'] as bool),
              revision: Value(json['revision'] as int),
            ),
      ]),
    );
  }

  /// Si falta enviar un cambio de lo mismo, vale el de este teléfono.
  Future<void> _savePlanned(PlannerKind kind, List<Json> items) async {
    if (items.isEmpty) return;
    for (final json in items) {
      if (kind != PlannerKind.project || json['removed'] != true) continue;
      // Una meta grande quitada no vuelve, y lo suyo ya no se envía (S-133).
      final id = json['id'] as String;
      for (final o in await _pending()) {
        if (o.projectId == id) {
          await _db.delete(_db.pendingOperations).delete(o.row);
        }
      }
      await _planner.removeStepsOf(id);
    }
    final pending = {
      for (final o in await _pending())
        if (o.planned == kind) o.row.entityId: o.payload,
    };
    for (final json in items) {
      await _planner.write(
        kind,
        pending[json[kind.key]] ?? json,
        revision: json['revision'] as int,
      );
    }
  }

  /// Una nota con un cambio sin enviar no se toca: al enviarlo se sabrá si otro
  /// teléfono la cambió (S-110).
  Future<void> _saveNotes(List<Json> notes) async {
    final pending = {
      for (final o in await _pending())
        if (o.isNote) o.row.entityId,
    };
    for (final json in notes) {
      if (pending.contains(json['localDate'])) continue;
      await _journal.writeNote(
        noteOfJson(json),
        revision: json['revision'] as int,
      );
    }
  }

  /// El servidor ya tiene [sent]. Si falta enviar otro cambio de esa nota, ahora
  /// parte de ella; salvo que otro teléfono la haya cambiado después.
  Future<void> _noteSent(PendingOperation sent, Json server) async {
    final later = await _pendingNotes(sent.row.entityId);
    if (later.isEmpty) return _saveNotes([server]);
    if (noteOfJson(server) != noteOfJson(sent.payload)) return;
    for (final o in later) {
      await _change(
        o,
        PendingOperationsCompanion(
          payload: Value(
            jsonEncode({...o.payload, 'baseRevision': server['revision']}),
          ),
        ),
      );
    }
  }

  /// Otro teléfono cambió esa nota: queda la suya, y la de aquí espera a que la
  /// persona elija. Si una de las dos se borró, queda la que tiene algo (S-145).
  Future<void> _keepBoth(Json json) async {
    final server = noteOfJson(json);
    final revision = json['revision'] as int;
    final local = (await _journal.findNote(server.date))?.toDomain();
    final pending = await _pendingNotes('${server.date}');
    for (final o in pending) {
      await _db.delete(_db.pendingOperations).delete(o.row);
    }
    if (local == null || local.isEmpty || local == server) {
      return _journal.writeNote(server, revision: revision);
    }
    if (!server.isEmpty) {
      await _journal.writeNote(server, revision: revision);
      return _journal.writeConflict(local);
    }
    await _journal.writeNote(local, revision: revision);
    await _db
        .into(_db.pendingOperations)
        .insert(
          PendingOperationsCompanion.insert(
            operationId: _newId(),
            type: 'saveDayNote',
            entityId: '${local.date}',
            payload: jsonEncode(local.toInput(baseRevision: revision)),
          ),
        );
  }

  Future<List<PendingOperation>> _pendingNotes(String date) async => [
    for (final o in await _pending())
      if (o.isNote && o.row.entityId == date) o,
  ];

  /// Si falta enviar un cambio de ese mes, vale el de este teléfono.
  Future<void> _saveReviews(List<Json> reviews) async {
    final pending = {
      for (final o in await _pending())
        if (o.isReview) o.row.entityId: o.payload,
    };
    for (final json in reviews) {
      await _journal.writeReview(
        reviewOfJson(pending[json['month']] ?? json),
        revision: json['revision'] as int,
      );
    }
  }

  /// Si falta enviar que se abrió o se quitó, sigue así.
  Future<void> _saveLetters(List<Json> letters) async {
    final pending = (await _pending()).where((o) => o.isLetter).toList();
    for (final json in letters) {
      final own = pending.where((o) => o.row.entityId == json['id']);
      final openedOn = own
          .map((o) => o.payload['openedOn'] as String?)
          .nonNulls
          .firstOrNull;
      await _journal.writeLetter(
        letterOfJson({...json, 'openedOn': json['openedOn'] ?? openedOn}),
        removed:
            json['removed'] == true ||
            own.any((o) => o.row.type == 'removeLetter'),
        revision: json['revision'] as int,
      );
    }
  }

  /// Si falta enviar un cambio de lo mismo, vale el de este teléfono.
  Future<void> _saveWins(List<Json> wins) async {
    final pending = {
      for (final o in await _pending())
        if (o.isWin) o.row.entityId: o.payload,
    };
    for (final json in wins) {
      final current = pending[json['id']] ?? json;
      await _journal.writeWin(
        winOfJson(current),
        removed: current['removed'] as bool,
        revision: json['revision'] as int,
      );
    }
  }

  /// Quita lo planeado que el servidor no aceptó. Lo que sí esté en la cuenta
  /// volverá a llegar. Los pasos de una meta grande que nunca llegó se van con
  /// ella.
  Future<void> _forgetPlanned(List<PendingOperation> rejected) async {
    for (final o in rejected) {
      final kind = o.planned;
      if (kind == null) continue;
      final id = o.row.entityId;
      if (kind == PlannerKind.project && !await _planner.isProjectKnown(id)) {
        for (final other in await _pending()) {
          if (other.projectId == id) {
            await _db.delete(_db.pendingOperations).delete(other.row);
          }
        }
        await _planner.removeStepsOf(id);
      }
      await _planner.delete(kind, id);
    }
  }

  /// Otro teléfono ya había empezado un reto en esa meta: el de aquí pasa a ser
  /// ese, con su premio y lo que falte enviar (S-77).
  Future<void> _adoptChallenge(String sentId, Json server) async {
    final id = server['id'] as String;
    if (id == sentId) return;
    await (_db.delete(_db.challenges)..where((c) => c.id.equals(sentId))).go();
    await (_db.update(_db.rewards)..where((r) => r.challengeId.equals(sentId)))
        .write(RewardsCompanion(challengeId: Value(id)));
    for (final o in await _pending()) {
      final field = o.isChallengeEnd
          ? 'id'
          : o.isReward
          ? 'challengeId'
          : null;
      if (field == null || o.payload[field] != sentId) continue;
      if (o.payload['end'] == ChallengeEnding.finished.wireName) {
        // Terminó el de aquí, no el otro: la app lo volverá a comprobar.
        await _db.delete(_db.pendingOperations).delete(o.row);
        continue;
      }
      await _change(
        o,
        PendingOperationsCompanion(
          payload: Value(jsonEncode({...o.payload, field: id})),
        ),
      );
    }
  }

  /// Si falta enviar que terminó, sigue terminado.
  Future<void> _saveChallenges(List<Json> challenges) async {
    final pending = {
      for (final o in await _pending())
        if (o.isChallengeEnd) o.payload['id']: o.payload,
    };
    await _db.batch(
      (batch) => batch.insertAllOnConflictUpdate(_db.challenges, [
        for (final json in challenges)
          ChallengesCompanion.insert(
            id: json['id'] as String,
            goalId: json['goalId'] as String,
            days: json['days'] as int,
            startedOn: json['startedOn'] as String,
            endedOn: Value(_ended(json, pending)['endedOn'] as String?),
            ending: Value(_ended(json, pending)['end'] as String?),
            revision: Value(json['revision'] as int),
          ),
      ]),
    );
  }

  static Json _ended(Json server, Map<Object?, Json> pending) =>
      server['end'] == null ? pending[server['id']] ?? server : server;

  /// Un premio por logro o reto: adopta el id del servidor. Si falta enviar un
  /// cambio de ese premio, vale el de este teléfono.
  Future<void> _saveRewards(List<Json> rewards) async {
    Object keyOf(Json json) =>
        json['challengeId'] ?? (json['goalId'], json['milestone']);
    final pending = {
      for (final o in await _pending())
        if (o.isReward) keyOf(o.payload): o.payload,
    };
    await _db.batch((batch) {
      for (final json in rewards) {
        final goalId = json['goalId'] as String;
        final milestone = json['milestone'] as int?;
        final challengeId = json['challengeId'] as String?;
        final current = pending[keyOf(json)] ?? json;
        batch
          ..deleteWhere(
            _db.rewards,
            (r) => _db.isSameReward(r, goalId, milestone, challengeId),
          )
          ..insert(
            _db.rewards,
            RewardsCompanion.insert(
              id: json['id'] as String,
              goalId: goalId,
              milestone: Value(milestone),
              challengeId: Value(challengeId),
              content: current['text'] as String,
              enjoyedOn: Value(current['enjoyedOn'] as String?),
              removed: Value(current['removed'] as bool),
              revision: Value(json['revision'] as int),
            ),
          );
      }
    });
  }

  /// Si falta enviar un cambio de horario, vale el de este teléfono.
  Future<void> _saveReminders(Json json) async {
    if ((await _pending()).any((o) => o.isReminders)) return;
    await _db
        .into(_db.reminderRows)
        .insertOnConflictUpdate(remindersOfJson(json).toRow());
  }

  Future<void> _change(
    PendingOperation operation,
    PendingOperationsCompanion values,
  ) => (_db.update(
    _db.pendingOperations,
  )..whereSamePrimaryKey(operation.row)).write(values);

  static Future<Result<T, SyncFailure>> _attempt<T>(
    Future<T> Function() step,
  ) async {
    try {
      return Ok(await step());
    } on DioException catch (e) {
      if (e.error is SessionEndedException) {
        return const Err(SyncFailure.sessionEnded);
      }
      return Err(e.isOffline ? SyncFailure.offline : SyncFailure.unavailable);
    } on Exception {
      return const Err(SyncFailure.unavailable);
    }
  }
}
