import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/areas_repository.dart';

class AreasRepositoryImpl implements AreasRepository {
  const AreasRepositoryImpl(this._db, this._newId);

  final AppDatabase _db;
  final String Function() _newId;

  @override
  Stream<List<Area>> watch() =>
      (_db.select(
        _db.areas,
      )..orderBy([(a) => OrderingTerm(expression: a.id)])).watch().map((rows) {
        final saved = {for (final row in rows) row.id: row};
        final own = saved.keys.toSet().difference({
          for (final area in Area.builtIn) area.id,
        });
        return [
          for (final area in Area.builtIn)
            if (saved[area.id] case final row?) ...[
              if (!row.removed) row.toDomain(),
            ] else
              area,
          for (final id in own)
            if (!saved[id]!.removed) saved[id]!.toDomain(),
        ];
      });

  @override
  Future<Result<void, AreaFailure>> save(Area area) =>
      _write(area, area.name!, removed: false);

  @override
  Future<Result<void, AreaFailure>> remove(Area area) =>
      _write(area, '', removed: true);

  Future<Result<void, AreaFailure>> _write(
    Area area,
    String name, {
    required bool removed,
  }) async {
    try {
      await _db.transaction(() async {
        await _db
            .into(_db.areas)
            .insertOnConflictUpdate(
              AreasCompanion.insert(
                id: area.id,
                name: name,
                style: area.style,
                removed: Value(removed),
              ),
            );
        await _db
            .into(_db.pendingOperations)
            .insert(
              PendingOperationsCompanion.insert(
                operationId: _newId(),
                type: 'saveArea',
                entityId: area.id,
                payload: jsonEncode({
                  'id': area.id,
                  'name': name,
                  'style': area.style,
                  'removed': removed,
                }),
              ),
            );
      });
      return const Ok(null);
    } on Exception {
      return const Err(AreaFailure.storage);
    }
  }
}

extension on AreaRow {
  Area toDomain() => Area(id: id, name: name, style: style);
}
