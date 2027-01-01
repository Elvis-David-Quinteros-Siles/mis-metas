import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/planner/domain/planner.dart';

/// Cada clase de cosa que se planea, con sus nombres en el esquema GraphQL.
enum PlannerKind {
  project('saveProject', 'project', 'projects'),
  step('saveProjectStep', 'step', 'projectSteps'),
  task('saveTask', 'task', 'tasks'),
  date('saveSpecialDate', 'specialDate', 'specialDates'),
  focus('setDayFocus', 'dayFocus', 'dayFocus', key: 'localDate');

  const PlannerKind(
    this.operation,
    this.answer,
    this.changes, {
    this.key = 'id',
  });

  factory PlannerKind.of(PlannerItem item) => switch (item) {
    Project() => project,
    ProjectStep() => step,
    Task() => task,
    SpecialDate() => date,
    DayFocus() => focus,
  };

  final String operation;

  /// Su nombre en la respuesta a esa operación.
  final String answer;

  /// Su lista en los cambios que se reciben.
  final String changes;

  /// El campo que distingue uno de otro.
  final String key;
}

/// Lee y escribe lo planeado. Una fila se escribe desde los datos de su
/// operación, que son los mismos que manda el servidor.
class PlannerStore {
  const PlannerStore(this._db);

  final AppDatabase _db;

  Set<ResultSetImplementation<dynamic, dynamic>> get tables => {
    _db.projects,
    _db.projectSteps,
    _db.tasks,
    _db.specialDates,
    _db.dayFocusRows,
  };

  /// En orden de creación, sin lo que se quitó.
  Future<List<PlannerItem>> read() async => [
    for (final row
        in await (_db.select(_db.projects)
              ..where((p) => p.removed.not())
              ..orderBy([(p) => OrderingTerm(expression: p.id)]))
            .get())
      Project(
        id: row.id,
        name: row.name,
        why: row.why,
        areaId: row.areaId,
        dueOn: _date(row.dueOn),
        finishedOn: _date(row.finishedOn),
      ),
    for (final row in await (_db.select(
      _db.projectSteps,
    )..where((s) => s.removed.not())).get())
      ProjectStep(
        id: row.id,
        projectId: row.projectId,
        text: row.content,
        position: row.position,
        plannedOn: _date(row.plannedOn),
        doneOn: _date(row.doneOn),
      ),
    for (final row
        in await (_db.select(_db.tasks)
              ..where((t) => t.removed.not())
              ..orderBy([(t) => OrderingTerm(expression: t.id)]))
            .get())
      Task(
        id: row.id,
        text: row.content,
        plannedOn: _date(row.plannedOn),
        doneOn: _date(row.doneOn),
      ),
    for (final row
        in await (_db.select(_db.specialDates)
              ..where((s) => s.removed.not())
              ..orderBy([(s) => OrderingTerm(expression: s.id)]))
            .get())
      SpecialDate(
        id: row.id,
        name: row.name,
        date: LocalDate.parse(row.onDate),
        yearly: row.yearly,
        remindBefore: row.remindBefore,
      ),
    for (final row in await _db.select(_db.dayFocusRows).get())
      DayFocus(
        LocalDate.parse(row.localDate),
        (jsonDecode(row.itemIds) as List).cast<String>(),
      ),
  ];

  /// Sin [revision], conserva la que tenía.
  Future<void> write(
    PlannerKind kind,
    Map<String, dynamic> json, {
    int? revision,
  }) async {
    final known = Value.absentIfNull(revision);
    final removed = Value(json['removed'] as bool? ?? false);
    switch (kind) {
      case PlannerKind.project:
        await _db
            .into(_db.projects)
            .insertOnConflictUpdate(
              ProjectsCompanion.insert(
                id: json['id'] as String,
                name: json['name'] as String,
                why: Value(json['why'] as String?),
                areaId: Value(json['areaId'] as String?),
                dueOn: Value(json['dueOn'] as String?),
                finishedOn: Value(json['finishedOn'] as String?),
                removed: removed,
                revision: known,
              ),
            );
      case PlannerKind.step:
        await _db
            .into(_db.projectSteps)
            .insertOnConflictUpdate(
              ProjectStepsCompanion.insert(
                id: json['id'] as String,
                projectId: json['projectId'] as String,
                content: json['text'] as String,
                position: json['position'] as int,
                plannedOn: Value(json['plannedOn'] as String?),
                doneOn: Value(json['doneOn'] as String?),
                removed: removed,
                revision: known,
              ),
            );
      case PlannerKind.task:
        await _db
            .into(_db.tasks)
            .insertOnConflictUpdate(
              TasksCompanion.insert(
                id: json['id'] as String,
                content: json['text'] as String,
                plannedOn: Value(json['plannedOn'] as String?),
                doneOn: Value(json['doneOn'] as String?),
                removed: removed,
                revision: known,
              ),
            );
      case PlannerKind.date:
        await _db
            .into(_db.specialDates)
            .insertOnConflictUpdate(
              SpecialDatesCompanion.insert(
                id: json['id'] as String,
                name: json['name'] as String,
                onDate: json['date'] as String,
                yearly: json['yearly'] as bool,
                remindBefore: Value(json['remindBefore'] as int?),
                removed: removed,
                revision: known,
              ),
            );
      case PlannerKind.focus:
        await _db
            .into(_db.dayFocusRows)
            .insertOnConflictUpdate(
              DayFocusRowsCompanion.insert(
                localDate: json['localDate'] as String,
                itemIds: jsonEncode(json['itemIds']),
                revision: known,
              ),
            );
    }
  }

  /// Borra la fila: si está en la cuenta, volverá a llegar.
  Future<void> delete(PlannerKind kind, String key) => switch (kind) {
    PlannerKind.project => (_db.delete(
      _db.projects,
    )..where((p) => p.id.equals(key))).go(),
    PlannerKind.step => (_db.delete(
      _db.projectSteps,
    )..where((s) => s.id.equals(key))).go(),
    PlannerKind.task => (_db.delete(
      _db.tasks,
    )..where((t) => t.id.equals(key))).go(),
    PlannerKind.date => (_db.delete(
      _db.specialDates,
    )..where((s) => s.id.equals(key))).go(),
    PlannerKind.focus => (_db.delete(
      _db.dayFocusRows,
    )..where((f) => f.localDate.equals(key))).go(),
  };

  /// Si el servidor tiene esa meta grande.
  Future<bool> isProjectKnown(String id) async =>
      await (_db.select(_db.projects)
            ..where((p) => p.id.equals(id) & p.revision.isBiggerThanValue(0)))
          .getSingleOrNull() !=
      null;

  /// Los pasos se van con su meta grande (S-133).
  Future<void> removeStepsOf(String projectId) =>
      (_db.update(
        _db.projectSteps,
      )..where((s) => s.projectId.equals(projectId))).write(
        const ProjectStepsCompanion(content: Value(''), removed: Value(true)),
      );

  Future<void> clear() async {
    await _db.delete(_db.projectSteps).go();
    await _db.delete(_db.projects).go();
    await _db.delete(_db.tasks).go();
    await _db.delete(_db.specialDates).go();
    await _db.delete(_db.dayFocusRows).go();
  }

  static LocalDate? _date(String? text) =>
      text == null ? null : LocalDate.parse(text);
}

extension PlannerItemToInput on PlannerItem {
  /// El estado completo. Al quitarlo no lleva sus textos.
  Map<String, Object?> toInput({bool removed = false}) => switch (this) {
    Project(
      :final id,
      :final name,
      :final why,
      :final areaId,
      :final dueOn,
      :final finishedOn,
    ) =>
      {
        'id': id,
        'name': removed ? '' : name,
        'why': removed ? null : why,
        'areaId': areaId,
        'dueOn': dueOn?.toString(),
        'finishedOn': finishedOn?.toString(),
        'removed': removed,
      },
    ProjectStep(
      :final id,
      :final projectId,
      :final text,
      :final position,
      :final plannedOn,
      :final doneOn,
    ) =>
      {
        'id': id,
        'projectId': projectId,
        'text': removed ? '' : text,
        'position': position,
        'plannedOn': plannedOn?.toString(),
        'doneOn': doneOn?.toString(),
        'removed': removed,
      },
    Task(:final id, :final text, :final plannedOn, :final doneOn) => {
      'id': id,
      'text': removed ? '' : text,
      'plannedOn': plannedOn?.toString(),
      'doneOn': doneOn?.toString(),
      'removed': removed,
    },
    SpecialDate(
      :final id,
      :final name,
      :final date,
      :final yearly,
      :final remindBefore,
    ) =>
      {
        'id': id,
        'name': removed ? '' : name,
        'date': '$date',
        'yearly': yearly,
        'remindBefore': remindBefore,
        'removed': removed,
      },
    DayFocus(:final date, :final itemIds) => {
      'localDate': '$date',
      'itemIds': removed ? const <String>[] : itemIds,
    },
  };
}
