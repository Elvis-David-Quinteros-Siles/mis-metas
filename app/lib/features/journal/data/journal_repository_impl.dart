import 'dart:convert';

import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/data/journal_store.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/journal_repository.dart';

class JournalRepositoryImpl implements JournalRepository {
  JournalRepositoryImpl(this._db, this._newId) : _store = JournalStore(_db);

  final AppDatabase _db;
  final String Function() _newId;
  final JournalStore _store;

  @override
  Stream<Journal> watch() => _db
      .watchTables(_store.tables)
      .asyncMap((_) => _db.transaction(_store.read))
      .distinct();

  @override
  Future<Result<void, JournalFailure>> saveNote(DayNote note) =>
      _write(() async {
        final current = await _store.findNote(note.date);
        await _store.deleteConflict(note.date);
        if ((current?.toDomain() ?? DayNote(note.date)) == note) return;
        await _store.writeNote(note);
        await _enqueue(
          'saveDayNote',
          note.date,
          note.toInput(baseRevision: current?.revision ?? 0),
        );
      });

  @override
  Future<Result<void, JournalFailure>> saveReview(MonthReview review) =>
      _write(() async {
        final row = await _store.findReview(review.month);
        if (review.helped == (row?.helped ?? '') &&
            review.change == (row?.change ?? '')) {
          return;
        }
        await _store.writeReview(review);
        await _enqueue('saveMonthReview', review.month, review.toInput());
      });

  @override
  Future<Result<void, JournalFailure>> saveOffered(LocalDate month) =>
      _write(() => _db.writeState(StateKey.reviewOffered, '$month'));

  Future<void> _enqueue(
    String type,
    LocalDate date,
    Map<String, Object?> payload,
  ) => _db
      .into(_db.pendingOperations)
      .insert(
        PendingOperationsCompanion.insert(
          operationId: _newId(),
          type: type,
          entityId: '$date',
          payload: jsonEncode(payload),
        ),
      );

  /// Todo lo que ocurre en [action] se guarda junto, o no se guarda.
  Future<Result<void, JournalFailure>> _write(
    Future<void> Function() action,
  ) async {
    try {
      await _db.transaction(action);
      return const Ok(null);
    } on Exception {
      return const Err(JournalFailure.storage);
    }
  }
}
