import 'dart:convert';

import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/planner/data/planner_store.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';

class PlannerRepositoryImpl implements PlannerRepository {
  PlannerRepositoryImpl(this._db, this._newId) : _store = PlannerStore(_db);

  final AppDatabase _db;
  final String Function() _newId;
  final PlannerStore _store;

  @override
  Stream<Planner> watch() => _db
      .watchTables(_store.tables)
      .asyncMap((_) => _db.transaction(_store.read))
      .map(Planner.of)
      .distinct();

  @override
  Future<Result<void, PlannerFailure>> save(
    Iterable<PlannerItem> items, {
    Iterable<PlannerItem> removed = const [],
  }) => _write(() async {
    for (final item in items) {
      await _put(item, item.toInput());
    }
    for (final item in removed) {
      await _remove(item);
    }
  });

  @override
  Future<Result<void, PlannerFailure>> remove(PlannerItem item) =>
      _write(() => _remove(item));

  Future<void> _remove(PlannerItem item) async {
    await _put(item, item.toInput(removed: true));
    // El servidor quita también sus pasos.
    if (item is Project) await _store.removeStepsOf(item.id);
  }

  Future<void> _put(PlannerItem item, Map<String, Object?> input) async {
    final kind = PlannerKind.of(item);
    await _store.write(kind, input);
    await _db
        .into(_db.pendingOperations)
        .insert(
          PendingOperationsCompanion.insert(
            operationId: _newId(),
            type: kind.operation,
            entityId: '${item.key}',
            payload: jsonEncode(input),
          ),
        );
  }

  /// Todo lo que ocurre en [action] se guarda junto, o no se guarda.
  Future<Result<void, PlannerFailure>> _write(
    Future<void> Function() action,
  ) async {
    try {
      await _db.transaction(action);
      return const Ok(null);
    } on Exception {
      return const Err(PlannerFailure.storage);
    }
  }
}
