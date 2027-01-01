import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

/// Cómo fue el día. Ninguno es malo (RF-32.2).
enum Mood { radiant, happy, calm, tired, tough }

/// La nota y el ánimo de una fecha: cada uno es opcional (RF-32.1).
final class DayNote extends Equatable {
  const DayNote(this.date, {this.text = '', this.mood});

  static const maxText = 500;

  /// Hoy y los 6 días anteriores (RF-32.3).
  static const _writableDays = 7;

  static bool canWrite(LocalDate date, {required LocalDate today}) =>
      date <= today && date > today.addDays(-_writableDays);

  final LocalDate date;
  final String text;
  final Mood? mood;

  bool get isEmpty => text.isEmpty && mood == null;

  @override
  List<Object?> get props => [date, text, mood];

  /// Su texto no se escribe en ningún registro.
  @override
  bool get stringify => false;
}
