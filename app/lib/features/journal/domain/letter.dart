import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

/// Un texto que se guarda cerrado hasta una fecha (RF-34.1). No se edita.
final class Letter extends Equatable {
  const Letter({
    required this.id,
    required this.text,
    required this.writtenOn,
    required this.openOn,
    this.openedOn,
  });

  static const maxText = 2000;
  static const _minDays = 7;
  static const _maxYears = 5;

  static LocalDate firstOpening(LocalDate today) => today.addDays(_minDays);

  /// Del 29 de febrero pasa al 28, como en el servidor.
  static LocalDate lastOpening(LocalDate today) {
    final date = LocalDate(today.year + _maxYears, today.month, today.day);
    return date.month == today.month ? date : date.addDays(-1);
  }

  /// El mismo día, [months] meses después, o el último de ese mes (S-155).
  static LocalDate monthsAfter(LocalDate today, int months) {
    final date = LocalDate(today.year, today.month + months, today.day);
    return date.day == today.day ? date : date.addDays(-date.day);
  }

  static bool canOpenOn(LocalDate date, {required LocalDate today}) =>
      date >= firstOpening(today) && date <= lastOpening(today);

  final String id;

  /// Para mostrarlo está [readableText].
  final String text;
  final LocalDate writtenOn;
  final LocalDate openOn;

  /// Nulo mientras sigue cerrada.
  final LocalDate? openedOn;

  bool get isOpened => openedOn != null;

  /// Nulo mientras sigue cerrada: la app dice que existe, no lo que dice
  /// (RF-34.2).
  String? get readableText => isOpened ? text : null;

  Letter opened(LocalDate on) => Letter(
    id: id,
    text: text,
    writtenOn: writtenOn,
    openOn: openOn,
    openedOn: on,
  );

  bool canBeOpened(LocalDate today) => !isOpened && openOn <= today;

  @override
  List<Object?> get props => [id, text, writtenOn, openOn, openedOn];

  /// Su texto no se escribe en ningún registro.
  @override
  bool get stringify => false;
}

/// La carta que Hoy ofrece abrir: la que espera desde hace más tiempo
/// (RF-34.3).
Letter? letterToOffer(Iterable<Letter> letters, LocalDate today) {
  final ready = [
    for (final letter in letters)
      if (letter.canBeOpened(today)) letter,
  ]..sort((a, b) => a.openOn.compareTo(b.openOn));
  return ready.firstOrNull;
}
