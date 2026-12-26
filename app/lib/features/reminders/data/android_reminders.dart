import 'dart:async';
import 'dart:ui';

import 'package:clock/clock.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/reminders/domain/phone_reminders.dart';
import 'package:mismetas/features/reminders/domain/reminder_plan.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';
import 'package:timezone/timezone.dart' as tz;

class AndroidReminders implements PhoneReminders {
  AndroidReminders(this._plugin);

  final AndroidFlutterLocalNotificationsPlugin _plugin;
  final _opened = StreamController<void>.broadcast();
  final _texts = lookupAppLocalizations(const Locale('es'));
  Future<void>? _ready;

  /// Lo programado desde que se abrió la app.
  Map<int, (PlannedReminder, PhoneReminderOptions)>? _current;

  @override
  Stream<void> get opened => _opened.stream;

  Future<void> _initialize() => _ready ??= _plugin.initialize(
    settings: const AndroidInitializationSettings('ic_notification'),
    onDidReceiveNotificationResponse: (_) => _opened.add(null),
  );

  @override
  Future<void> replace(
    List<PlannedReminder> plan,
    PhoneReminderOptions options,
  ) async {
    await _initialize();
    final before = _current;
    // Al abrir la app no se sabe qué quedó programado: se empieza de nuevo.
    if (before == null) await _plugin.cancelAll();
    final current = _current = {...?before};
    final ids = {for (final reminder in plan) reminder.id};
    for (final id in current.keys.toSet().difference(ids)) {
      await _plugin.cancel(id: id);
      current.remove(id);
    }
    for (final reminder in plan) {
      final wanted = (reminder, options);
      if (current[reminder.id] == wanted) continue;
      await _schedule(reminder, options);
      current[reminder.id] = wanted;
    }
  }

  Future<void> _schedule(
    PlannedReminder reminder,
    PhoneReminderOptions options,
  ) {
    final isMorning = reminder.kind == ReminderKind.morning;
    final title = isMorning ? _texts.morningReminder : _texts.eveningReminder;
    final goals = reminder.goals;
    final body = goals == null
        ? _texts.generalReminder
        : options.showGoals
        ? goals.join(', ')
        : isMorning
        ? _texts.morningReminderCount(goals.length)
        : _texts.eveningReminderCount(goals.length);
    final details = AndroidNotificationDetails(
      'avisos',
      _texts.reminders,
      visibility: NotificationVisibility.public,
      styleInformation: BigTextStyleInformation(body),
    );
    final mode = options.exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    if (reminder.isGeneral) {
      // El paquete toma la hora actual como inicio de la repetición. Con otra
      // hora, la primera es la del día 15 y no la de hoy (RF-06.9).
      return withClock(
        Clock.fixed(reminder.at),
        () => _plugin.periodicallyShowWithDuration(
          id: reminder.id,
          title: title,
          body: body,
          repeatDurationInterval: const Duration(days: 1),
          notificationDetails: details,
          scheduleMode: mode,
        ),
      );
    }
    return _plugin.zonedSchedule(
      id: reminder.id,
      title: title,
      body: body,
      // El instante ya está calculado con la zona horaria del teléfono.
      scheduledDate: tz.TZDateTime.from(reminder.at, tz.UTC),
      notificationDetails: details,
      scheduleMode: mode,
    );
  }

  @override
  Future<bool> isAllowed() async =>
      await _plugin.areNotificationsEnabled() ?? false;

  @override
  Future<bool> requestPermission() async =>
      await _plugin.requestNotificationsPermission() ?? false;

  @override
  Future<bool> isExactAllowed() async =>
      await _plugin.canScheduleExactNotifications() ?? false;

  @override
  Future<bool> requestExact() async =>
      await _plugin.requestExactAlarmsPermission() ?? false;
}
