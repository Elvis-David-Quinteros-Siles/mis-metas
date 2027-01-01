import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/journal_repository.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/domain/win.dart';

typedef JournalResult = Result<void, JournalFailure>;

class JournalUseCases {
  const JournalUseCases(this._repository, this._newId, this._now);

  final JournalRepository _repository;
  final String Function() _newId;
  final DateTime Function() _now;

  LocalDate get today => LocalDate.of(_now());

  Stream<Journal> watch() => _repository.watch();

  /// Hoy y los 6 días anteriores. Una nota más antigua solo se puede borrar
  /// (RF-32.3).
  Future<JournalResult> saveNote(DayNote note) async {
    final clean = DayNote(note.date, text: note.text.trim(), mood: note.mood);
    if (note.date > today ||
        (!clean.isEmpty && !DayNote.canWrite(note.date, today: today))) {
      return const Err(JournalFailure.dateNotAllowed);
    }
    return clean.text.length > DayNote.maxText
        ? const Err(JournalFailure.textTooLong)
        : _repository.saveNote(clean);
  }

  /// Elige una de las dos versiones, aunque la fecha ya no se pueda escribir
  /// (S-110).
  Future<JournalResult> keep(DayNote chosen) => _repository.saveNote(chosen);

  Future<JournalResult> saveReview(MonthReview review) async {
    final clean = MonthReview(
      review.month,
      helped: review.helped.trim(),
      change: review.change.trim(),
    );
    return clean.helped.length > MonthReview.maxText ||
            clean.change.length > MonthReview.maxText
        ? const Err(JournalFailure.textTooLong)
        : _repository.saveReview(clean);
  }

  Future<JournalResult> reviewOffered(LocalDate month) =>
      _repository.saveOffered(month);

  Future<JournalResult> writeLetter(String text, LocalDate openOn) async {
    final letter = Letter(
      id: _newId(),
      text: text.trim(),
      writtenOn: today,
      openOn: openOn,
    );
    return switch (_textFailure(letter.text, Letter.maxText)) {
      final failure? => Err(failure),
      _ when !Letter.canOpenOn(openOn, today: today) => const Err(
        JournalFailure.dateNotAllowed,
      ),
      _ => _repository.writeLetter(letter),
    };
  }

  /// Solo desde su día (RF-34.3).
  Future<JournalResult> openLetter(Letter letter) async =>
      letter.canBeOpened(today)
      ? _repository.openLetter(letter.id, today)
      : const Err(JournalFailure.dateNotAllowed);

  Future<JournalResult> removeLetter(Letter letter) =>
      _repository.removeLetter(letter);

  /// Sin [id], agrega uno nuevo.
  Future<JournalResult> saveWin({
    required String text,
    required LocalDate date,
    String? id,
  }) async {
    final win = Win(id: id ?? _newId(), text: text.trim(), date: date);
    return switch (_textFailure(win.text, Win.maxText)) {
      final failure? => Err(failure),
      _ when date > today => const Err(JournalFailure.dateNotAllowed),
      _ => _repository.saveWin(win),
    };
  }

  Future<JournalResult> removeWin(Win win) => _repository.removeWin(win);

  Future<JournalResult> yearOffered(int year) =>
      _repository.saveOfferedYear(year);

  static JournalFailure? _textFailure(String text, int max) => text.isEmpty
      ? JournalFailure.textMissing
      : text.length > max
      ? JournalFailure.textTooLong
      : null;
}
