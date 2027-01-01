import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';

enum JournalFailure { textTooLong, dateNotAllowed, storage }

abstract interface class JournalRepository {
  Stream<Journal> watch();

  /// Deja la nota de esa fecha como [note]; vacía, la borra. Si había dos
  /// versiones, esta es la elegida.
  Future<Result<void, JournalFailure>> saveNote(DayNote note);

  Future<Result<void, JournalFailure>> saveReview(MonthReview review);

  /// La revisión de ese mes no se vuelve a ofrecer en este teléfono.
  Future<Result<void, JournalFailure>> saveOffered(LocalDate month);
}
