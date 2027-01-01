import 'dart:async';

import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/journal_repository.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/domain/win.dart';

/// Notas, revisiones, cartas y logros en memoria.
class FakeJournal implements JournalRepository {
  FakeJournal({
    Iterable<DayNote> notes = const [],
    Iterable<DayNote> conflicts = const [],
    List<Letter> letters = const [],
    List<Win> wins = const [],
    LocalDate? offeredMonth,
    int? offeredYear,
  }) : journal = Journal(
         notes: {for (final note in notes) note.date: note},
         conflicts: {for (final note in conflicts) note.date: note},
         letters: letters,
         wins: wins,
         offeredMonth: offeredMonth,
         offeredYear: offeredYear,
       );

  Journal journal;
  bool fails = false;
  int saves = 0;
  final _changes = StreamController<void>.broadcast(sync: true);

  /// Lo que llega de otro teléfono.
  void receive(DayNote note) =>
      _set(notes: {...journal.notes, note.date: note});

  void _set({
    Map<LocalDate, DayNote>? notes,
    Map<LocalDate, DayNote>? conflicts,
    Map<LocalDate, MonthReview>? reviews,
    List<Letter>? letters,
    List<Win>? wins,
    LocalDate? offeredMonth,
    int? offeredYear,
  }) {
    journal = Journal(
      notes: notes ?? journal.notes,
      conflicts: conflicts ?? journal.conflicts,
      reviews: reviews ?? journal.reviews,
      letters: letters ?? journal.letters,
      wins: wins ?? journal.wins,
      offeredMonth: offeredMonth ?? journal.offeredMonth,
      offeredYear: offeredYear ?? journal.offeredYear,
    );
    _changes.add(null);
  }

  @override
  Stream<Journal> watch() => Stream.multi((listener) {
    listener.add(journal);
    final changes = _changes.stream.listen((_) => listener.add(journal));
    listener.onCancel = () => unawaited(changes.cancel());
  });

  Future<Result<void, JournalFailure>> _save(void Function() change) async {
    if (fails) return const Err(JournalFailure.storage);
    saves++;
    change();
    return const Ok(null);
  }

  @override
  Future<Result<void, JournalFailure>> saveNote(DayNote note) => _save(
    () => _set(
      notes: {
        for (final other in journal.notes.values)
          if (other.date != note.date) other.date: other,
        if (!note.isEmpty) note.date: note,
      },
      conflicts: {...journal.conflicts}..remove(note.date),
    ),
  );

  @override
  Future<Result<void, JournalFailure>> saveReview(MonthReview review) =>
      _save(() => _set(reviews: {...journal.reviews, review.month: review}));

  @override
  Future<Result<void, JournalFailure>> saveOffered(LocalDate month) =>
      _save(() => _set(offeredMonth: month));

  @override
  Future<Result<void, JournalFailure>> writeLetter(Letter letter) =>
      _save(() => _set(letters: [...journal.letters, letter]));

  @override
  Future<Result<void, JournalFailure>> openLetter(String id, LocalDate on) =>
      _save(
        () => _set(
          letters: [
            for (final letter in journal.letters)
              letter.id == id ? letter.opened(on) : letter,
          ],
        ),
      );

  @override
  Future<Result<void, JournalFailure>> removeLetter(Letter letter) => _save(
    () => _set(
      letters: [
        for (final other in journal.letters)
          if (other.id != letter.id) other,
      ],
    ),
  );

  @override
  Future<Result<void, JournalFailure>> saveWin(Win win) =>
      _save(() => _set(wins: [..._without(win), win]));

  @override
  Future<Result<void, JournalFailure>> removeWin(Win win) =>
      _save(() => _set(wins: _without(win)));

  List<Win> _without(Win win) => [
    for (final other in journal.wins)
      if (other.id != win.id) other,
  ];

  @override
  Future<Result<void, JournalFailure>> saveOfferedYear(int year) =>
      _save(() => _set(offeredYear: year));
}
