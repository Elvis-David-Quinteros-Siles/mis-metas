import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';

enum ReminderKind { morning, evening }

final class PlannedReminder extends Equatable {
  const PlannedReminder(this.kind, this.at, this.goals);

  final ReminderKind kind;
  final DateTime at;

  /// Textos de las metas que faltan ese día. Nulo en el aviso general, que se
  /// repite cada día desde [at] (RF-06.9).
  final List<String>? goals;

  bool get isGeneral => goals == null;

  /// El mismo aviso del mismo día tiene siempre el mismo número.
  int get id => isGeneral
      ? kind.index
      : 10 +
            LocalDate(2026, 1, 1).daysUntil(LocalDate.of(at)) *
                ReminderKind.values.length +
            kind.index;

  @override
  List<Object?> get props => [kind, at, goals];

  @override
  bool get stringify => false;
}

/// Días con la cantidad de metas. Después sigue el aviso general.
const plannedDays = 14;

List<PlannedReminder> planReminders(
  List<TrackedGoal> goals,
  ReminderSettings settings,
  DateTime now,
) {
  if (goals.isEmpty) return const [];
  final times = {
    if (settings.morningEnabled) ReminderKind.morning: settings.morningTime,
    if (settings.eveningEnabled) ReminderKind.evening: settings.eveningTime,
  };
  final today = LocalDate.of(now);
  DateTime moment(int day, ReminderTime time) {
    final midnight = today.addDays(day).midnight;
    return DateTime(
      midnight.year,
      midnight.month,
      midnight.day,
      time.hour,
      time.minute,
    );
  }

  List<String> missing(LocalDate date) => [
    for (final g in goals)
      if (g.goal.isScheduledOn(date) && !g.isFulfilledOn(date))
        g.goal.details.text,
  ];

  return [
    for (var day = 0; day < plannedDays; day++)
      if (missing(today.addDays(day)) case final texts when texts.isNotEmpty)
        for (final MapEntry(:key, :value) in times.entries)
          if (moment(day, value) case final at when at.isAfter(now))
            PlannedReminder(key, at, texts),
    for (final MapEntry(:key, :value) in times.entries)
      PlannedReminder(key, moment(plannedDays, value), null),
  ];
}
