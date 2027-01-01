import 'package:equatable/equatable.dart';

/// Día del calendario del teléfono, sin hora ni zona horaria.
final class LocalDate extends Equatable implements Comparable<LocalDate> {
  LocalDate(int year, int month, int day)
    : _utc = DateTime.utc(year, month, day);

  /// El día en que cae [moment] en la zona horaria del teléfono.
  factory LocalDate.of(DateTime moment) {
    final local = moment.toLocal();
    return LocalDate(local.year, local.month, local.day);
  }

  /// Formato `2026-12-25`.
  factory LocalDate.parse(String text) {
    final [year, month, day] = text.split('-').map(int.parse).toList();
    return LocalDate(year, month, day);
  }

  // En UTC todos los días duran 24 horas: sumar días es exacto.
  final DateTime _utc;

  int get year => _utc.year;
  int get month => _utc.month;
  int get day => _utc.day;

  /// De 1 (lunes) a 7 (domingo).
  int get weekday => _utc.weekday;

  /// El lunes de su semana, que va de lunes a domingo (RF-27.1).
  LocalDate get monday => addDays(1 - weekday);

  /// El instante en que empieza el día en este teléfono.
  DateTime get midnight => DateTime(_utc.year, _utc.month, _utc.day);

  LocalDate addDays(int days) =>
      LocalDate(_utc.year, _utc.month, _utc.day + days);

  int daysUntil(LocalDate other) => other._utc.difference(_utc).inDays;

  @override
  int compareTo(LocalDate other) => _utc.compareTo(other._utc);

  bool operator <(LocalDate other) => compareTo(other) < 0;
  bool operator <=(LocalDate other) => compareTo(other) <= 0;
  bool operator >(LocalDate other) => compareTo(other) > 0;
  bool operator >=(LocalDate other) => compareTo(other) >= 0;

  @override
  List<Object?> get props => [_utc];

  @override
  String toString() => _utc.toIso8601String().substring(0, 10);
}
