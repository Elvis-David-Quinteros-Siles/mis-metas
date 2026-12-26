import 'package:equatable/equatable.dart';

/// Hora local, sin fecha.
final class ReminderTime extends Equatable {
  const ReminderTime(this.hour, this.minute);

  /// Formato `07:40`; acepta también los segundos.
  factory ReminderTime.parse(String text) {
    final parts = text.split(':');
    return ReminderTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  final int hour;
  final int minute;

  @override
  List<Object?> get props => [hour, minute];

  @override
  String toString() =>
      '${'$hour'.padLeft(2, '0')}:${'$minute'.padLeft(2, '0')}';
}

/// Horarios de la cuenta: son los mismos en todos sus teléfonos.
final class ReminderSettings extends Equatable {
  const ReminderSettings({
    this.morningTime = const ReminderTime(7, 40),
    this.morningEnabled = true,
    this.eveningTime = const ReminderTime(20, 40),
    this.eveningEnabled = true,
  });

  final ReminderTime morningTime;
  final bool morningEnabled;
  final ReminderTime eveningTime;
  final bool eveningEnabled;

  ReminderSettings copyWith({
    ReminderTime? morningTime,
    bool? morningEnabled,
    ReminderTime? eveningTime,
    bool? eveningEnabled,
  }) => ReminderSettings(
    morningTime: morningTime ?? this.morningTime,
    morningEnabled: morningEnabled ?? this.morningEnabled,
    eveningTime: eveningTime ?? this.eveningTime,
    eveningEnabled: eveningEnabled ?? this.eveningEnabled,
  );

  @override
  List<Object?> get props => [
    morningTime,
    morningEnabled,
    eveningTime,
    eveningEnabled,
  ];
}

/// Preferencias que se quedan en este teléfono (P-12).
final class PhoneReminderOptions extends Equatable {
  const PhoneReminderOptions({this.showGoals = false, this.exact = false});

  /// Muestra cuáles son las metas, también en la pantalla bloqueada (RF-06.8).
  final bool showGoals;

  /// «Hora exacta» (RF-06.7).
  final bool exact;

  @override
  List<Object?> get props => [showGoals, exact];
}
