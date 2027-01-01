import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/domain/win.dart';

/// Las dos respuestas de la revisión de un mes; [month] es su primer día
/// (RF-33.5).
final class MonthReview extends Equatable {
  const MonthReview(this.month, {this.helped = '', this.change = ''});

  static const maxText = 500;

  final LocalDate month;
  final String helped;
  final String change;

  @override
  List<Object?> get props => [month, helped, change];

  @override
  bool get stringify => false;
}

/// Todo lo escrito en las notas, las revisiones, las cartas y «Lo logré».
final class Journal extends Equatable {
  const Journal({
    this.notes = const {},
    this.conflicts = const {},
    this.reviews = const {},
    this.letters = const [],
    this.wins = const [],
    this.offeredMonth,
    this.offeredYear,
  });

  /// Sin las vacías.
  final Map<LocalDate, DayNote> notes;

  /// Lo que se escribió en este teléfono cuando otro ya había cambiado esa
  /// nota. Espera a que la persona elija (S-110).
  final Map<LocalDate, DayNote> conflicts;

  final Map<LocalDate, MonthReview> reviews;

  /// Sin las quitadas, por la fecha en que se abren.
  final List<Letter> letters;

  /// Lo agregado a mano a «Lo logré».
  final List<Win> wins;

  /// El primer día del último mes cuya revisión se ofreció en Hoy.
  final LocalDate? offeredMonth;

  /// El último año cuyo resumen se ofreció en Hoy.
  final int? offeredYear;

  DayNote noteOn(LocalDate date) => notes[date] ?? DayNote(date);

  MonthReview reviewOf(LocalDate month) => reviews[month] ?? MonthReview(month);

  @override
  List<Object?> get props => [
    notes,
    conflicts,
    reviews,
    letters,
    wins,
    offeredMonth,
    offeredYear,
  ];

  @override
  bool get stringify => false;
}
