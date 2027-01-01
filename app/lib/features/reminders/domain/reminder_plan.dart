import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';

enum ReminderKind { morning, evening }

/// Una fecha especial y los días que faltan para ella.
typedef DateNotice = ({String name, int daysLeft});

final class PlannedReminder extends Equatable {
  const PlannedReminder(
    this.kind,
    this.at,
    this.goals, {
    this.dates = const [],
  });

  final ReminderKind kind;
  final DateTime at;

  /// Textos de las metas que faltan ese día. Nulo en el aviso general, que se
  /// repite cada día desde [at] (RF-06.9).
  final List<String>? goals;

  /// Solo en el aviso de la mañana (RF-31.5).
  final List<DateNotice> dates;

  bool get isGeneral => goals == null;

  /// El mismo aviso del mismo día tiene siempre el mismo número.
  int get id => isGeneral
      ? kind.index
      : 10 +
            LocalDate(2026, 1, 1).daysUntil(LocalDate.of(at)) *
                ReminderKind.values.length +
            kind.index;

  @override
  List<Object?> get props => [kind, at, goals, dates];

  @override
  bool get stringify => false;
}

/// Días con la cantidad de metas. Después sigue el aviso general.
const plannedDays = 14;

/// Días con las fechas especiales, aunque no se abra la app (S-135).
const plannedDateDays = 365;

List<PlannedReminder> planReminders(
  List<TrackedGoal> goals,
  ReminderSettings settings,
  DateTime now, {
  List<SpecialDate> dates = const [],
}) {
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

  // De noche no se nombra una meta de veces por semana: puede hacerse otro día
  // (S-118).
  List<String> missing(LocalDate date, ReminderKind kind) => [
    for (final g in goals)
      if (g.isOpenOn(date) &&
          (kind == ReminderKind.morning || g.goal.weeklyTimesOn(date) == null))
        g.goal.details.text,
  ];

  // El día en que se recuerda cada una, contando desde hoy.
  final notices = <int, List<DateNotice>>{};
  for (final date in dates) {
    final day = date.nextReminder(today);
    if (day == null) continue;
    final notice = (name: date.name, daysLeft: date.remindBefore!);
    (notices[today.daysUntil(day)] ??= []).add(notice);
  }
  final days = {
    for (var day = 0; day < plannedDays; day++) day,
    ...notices.keys.where((day) => day < plannedDateDays).toList()..sort(),
  };

  final generalDay = goals.isEmpty
      ? null
      : _firstActiveDay(goals, today.addDays(plannedDays));
  return [
    for (final day in days)
      for (final MapEntry(:key, :value) in times.entries)
        if (moment(day, value) case final at when at.isAfter(now))
          if ((
                day < plannedDays
                    ? missing(today.addDays(day), key)
                    : const <String>[],
                key == ReminderKind.morning
                    ? notices[day] ?? const <DateNotice>[]
                    : const <DateNotice>[],
              )
              case (final texts, final near)
              when texts.isNotEmpty || near.isNotEmpty)
            PlannedReminder(key, at, texts, dates: near),
    if (generalDay != null)
      for (final MapEntry(:key, :value) in times.entries)
        PlannedReminder(key, moment(today.daysUntil(generalDay), value), null),
  ];
}

/// Desde [date], el primer día con alguna meta que no esté en pausa. Nulo si
/// todas lo están sin fecha final (RF-26.3).
LocalDate? _firstActiveDay(List<TrackedGoal> goals, LocalDate date) {
  LocalDate? first;
  for (final g in goals) {
    final pause = g.goal.pauseAt(date);
    if (pause == null || pause.from > date) return date;
    final back = pause.until?.addDays(1);
    if (back != null && (first == null || back < first)) first = back;
  }
  return first;
}
