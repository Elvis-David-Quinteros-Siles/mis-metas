import 'package:drift/drift.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/domain/win.dart';

/// Lee y escribe las notas, las revisiones, las cartas y «Lo logré».
class JournalStore {
  const JournalStore(this._db);

  final AppDatabase _db;

  Set<ResultSetImplementation<dynamic, dynamic>> get tables => {
    _db.dayNotes,
    _db.noteConflicts,
    _db.monthReviews,
    _db.letters,
    _db.wins,
    _db.appStates,
  };

  Future<Journal> read() async {
    final notes = [
      for (final row in await _db.select(_db.dayNotes).get()) row.toDomain(),
    ];
    final conflicts = [
      for (final row in await _db.select(_db.noteConflicts).get())
        row.toDomain(),
    ];
    final reviews = [
      for (final row in await _db.select(_db.monthReviews).get())
        MonthReview(
          LocalDate.parse(row.month),
          helped: row.helped,
          change: row.change,
        ),
    ];
    final letters = [
      for (final row
          in await (_db.select(_db.letters)
                ..where((l) => l.removed.not())
                ..orderBy([
                  (l) => OrderingTerm(expression: l.openOn),
                  (l) => OrderingTerm(expression: l.id),
                ]))
              .get())
        row.toDomain(),
    ];
    final wins = [
      for (final row
          in await (_db.select(_db.wins)
                ..where((w) => w.removed.not())
                ..orderBy([(w) => OrderingTerm(expression: w.id)]))
              .get())
        Win(id: row.id, text: row.content, date: LocalDate.parse(row.onDate)),
    ];
    final offered = await _db.readState(StateKey.reviewOffered);
    final offeredYear = await _db.readState(StateKey.yearOffered);
    return Journal(
      notes: {
        for (final note in notes)
          if (!note.isEmpty) note.date: note,
      },
      conflicts: {for (final note in conflicts) note.date: note},
      reviews: {for (final review in reviews) review.month: review},
      letters: letters,
      wins: wins,
      offeredMonth: offered == null ? null : LocalDate.parse(offered),
      offeredYear: offeredYear == null ? null : int.parse(offeredYear),
    );
  }

  Future<DayNoteRow?> findNote(LocalDate date) => (_db.select(
    _db.dayNotes,
  )..where((n) => n.localDate.equals('$date'))).getSingleOrNull();

  /// Sin [revision], conserva la que tenía.
  Future<void> writeNote(DayNote note, {int? revision}) => _db
      .into(_db.dayNotes)
      .insertOnConflictUpdate(
        DayNotesCompanion.insert(
          localDate: '${note.date}',
          content: note.text,
          mood: Value(note.mood?.wireName),
          revision: Value.absentIfNull(revision),
        ),
      );

  Future<void> deleteNote(String date) =>
      (_db.delete(_db.dayNotes)..where((n) => n.localDate.equals(date))).go();

  Future<void> writeConflict(DayNote note) => _db
      .into(_db.noteConflicts)
      .insertOnConflictUpdate(
        NoteConflictsCompanion.insert(
          localDate: '${note.date}',
          content: note.text,
          mood: Value(note.mood?.wireName),
        ),
      );

  Future<void> deleteConflict(LocalDate date) => (_db.delete(
    _db.noteConflicts,
  )..where((n) => n.localDate.equals('$date'))).go();

  Future<MonthReviewRow?> findReview(LocalDate month) => (_db.select(
    _db.monthReviews,
  )..where((r) => r.month.equals('$month'))).getSingleOrNull();

  Future<void> writeReview(MonthReview review, {int? revision}) => _db
      .into(_db.monthReviews)
      .insertOnConflictUpdate(
        MonthReviewsCompanion.insert(
          month: '${review.month}',
          helped: review.helped,
          change: review.change,
          revision: Value.absentIfNull(revision),
        ),
      );

  Future<void> deleteReview(String month) =>
      (_db.delete(_db.monthReviews)..where((r) => r.month.equals(month))).go();

  Future<Letter?> findLetter(String id) async =>
      (await (_db.select(
            _db.letters,
          )..where((l) => l.id.equals(id) & l.removed.not())).getSingleOrNull())
          ?.toDomain();

  /// Con [removed], guarda la fila sin su texto.
  Future<void> writeLetter(
    Letter letter, {
    bool removed = false,
    int? revision,
  }) => _db
      .into(_db.letters)
      .insertOnConflictUpdate(
        LettersCompanion.insert(
          id: letter.id,
          content: removed ? '' : letter.text,
          writtenOn: '${letter.writtenOn}',
          openOn: '${letter.openOn}',
          openedOn: Value(letter.openedOn?.toString()),
          removed: Value(removed),
          revision: Value.absentIfNull(revision),
        ),
      );

  Future<void> deleteLetter(String id) =>
      (_db.delete(_db.letters)..where((l) => l.id.equals(id))).go();

  /// Con [removed], guarda la fila sin su texto.
  Future<void> writeWin(Win win, {bool removed = false, int? revision}) => _db
      .into(_db.wins)
      .insertOnConflictUpdate(
        WinsCompanion.insert(
          id: win.id,
          content: removed ? '' : win.text,
          onDate: '${win.date}',
          removed: Value(removed),
          revision: Value.absentIfNull(revision),
        ),
      );

  Future<void> deleteWin(String id) =>
      (_db.delete(_db.wins)..where((w) => w.id.equals(id))).go();

  Future<void> clear() async {
    await _db.delete(_db.dayNotes).go();
    await _db.delete(_db.noteConflicts).go();
    await _db.delete(_db.monthReviews).go();
    await _db.delete(_db.letters).go();
    await _db.delete(_db.wins).go();
  }
}

/// Con los nombres del esquema GraphQL.
DayNote noteOfJson(Map<String, dynamic> json) => _note(
  json['localDate'] as String,
  json['text'] as String,
  json['mood'] as String?,
);

MonthReview reviewOfJson(Map<String, dynamic> json) => MonthReview(
  LocalDate.parse(json['month'] as String),
  helped: json['helped'] as String,
  change: json['change'] as String,
);

Letter letterOfJson(Map<String, dynamic> json) => _letter(
  json['id'] as String,
  json['text'] as String,
  json['writtenOn'] as String,
  json['openOn'] as String,
  json['openedOn'] as String?,
);

Win winOfJson(Map<String, dynamic> json) => Win(
  id: json['id'] as String,
  text: json['text'] as String,
  date: LocalDate.parse(json['date'] as String),
);

Letter _letter(
  String id,
  String text,
  String writtenOn,
  String openOn,
  String? openedOn,
) => Letter(
  id: id,
  text: text,
  writtenOn: LocalDate.parse(writtenOn),
  openOn: LocalDate.parse(openOn),
  openedOn: openedOn == null ? null : LocalDate.parse(openedOn),
);

extension LetterRowToDomain on LetterRow {
  Letter toDomain() => _letter(id, content, writtenOn, openOn, openedOn);
}

extension LetterToInput on Letter {
  Map<String, Object?> toInput() => {
    'id': id,
    'text': text,
    'writtenOn': '$writtenOn',
    'openOn': '$openOn',
  };
}

extension WinToInput on Win {
  Map<String, Object?> toInput({bool removed = false}) => {
    'id': id,
    'text': removed ? '' : text,
    'date': '$date',
    'removed': removed,
  };
}

DayNote _note(String date, String text, String? mood) => DayNote(
  LocalDate.parse(date),
  text: text,
  mood: mood == null ? null : enumOf(Mood.values, mood),
);

extension DayNoteRowToDomain on DayNoteRow {
  DayNote toDomain() => _note(localDate, content, mood);
}

extension NoteConflictRowToDomain on NoteConflictRow {
  DayNote toDomain() => _note(localDate, content, mood);
}

extension DayNoteToInput on DayNote {
  Map<String, Object?> toInput({required int baseRevision}) => {
    'localDate': '$date',
    'text': text,
    'mood': mood?.wireName,
    'baseRevision': baseRevision,
  };
}

extension MonthReviewToInput on MonthReview {
  Map<String, Object?> toInput() => {
    'month': '$month',
    'helped': helped,
    'change': change,
  };
}
