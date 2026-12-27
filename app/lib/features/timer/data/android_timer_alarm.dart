import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/core/phone_notifications.dart';
import 'package:mismetas/features/timer/domain/goal_timer.dart';
import 'package:mismetas/features/timer/domain/timer_alarm.dart';
import 'package:timezone/timezone.dart' as tz;

class AndroidTimerAlarm implements TimerAlarm {
  AndroidTimerAlarm(this._notifications, this._now);

  final PhoneNotifications _notifications;
  final DateTime Function() _now;
  final _texts = lookupAppLocalizations(const Locale('es'));

  AndroidFlutterLocalNotificationsPlugin get _plugin => _notifications.plugin;

  @override
  Stream<void> get opened => _notifications.timerTapped;

  AndroidNotificationDetails get _end => AndroidNotificationDetails(
    'temporizador-final',
    _texts.timerEndChannel,
    importance: Importance.max,
    priority: Priority.high,
    sound: const RawResourceAndroidNotificationSound('campana'),
    category: AndroidNotificationCategory.alarm,
    visibility: NotificationVisibility.public,
  );

  @override
  Future<void> schedule(GoalTimer timer) async {
    final end = timer.endsAt;
    if (end == null) return cancel();
    await _notifications.initialize();
    // Si queda a la vista el final del anterior, el de este no sonaría.
    await _plugin.cancel(id: PhoneNotifications.timerEnd);
    await _plugin.zonedSchedule(
      id: PhoneNotifications.timerEnd,
      title: _texts.timerEnd,
      body: _texts.timerEndBody,
      scheduledDate: tz.TZDateTime.from(end, tz.UTC),
      notificationDetails: _end,
      scheduleMode: await isPunctual()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
    // Android dibuja los segundos y la quita sola al llegar a cero.
    await _plugin.show(
      id: PhoneNotifications.timerRunning,
      title: _texts.timerRunning,
      notificationDetails: AndroidNotificationDetails(
        'temporizador',
        _texts.timerChannel,
        importance: Importance.low,
        priority: Priority.low,
        category: AndroidNotificationCategory.stopwatch,
        visibility: NotificationVisibility.public,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        when: end.millisecondsSinceEpoch,
        usesChronometer: true,
        chronometerCountDown: true,
        timeoutAfter: end.difference(_now()).inMilliseconds,
      ),
    );
  }

  @override
  Future<void> cancel() async {
    await _notifications.initialize();
    await _plugin.cancel(id: PhoneNotifications.timerEnd);
    await _plugin.cancel(id: PhoneNotifications.timerRunning);
  }

  @override
  Future<void> ring() async {
    await _notifications.initialize();
    await _plugin.cancel(id: PhoneNotifications.timerRunning);
    final shown = await _plugin.getActiveNotifications();
    if (shown.any((n) => n.id == PhoneNotifications.timerEnd)) return;
    // Sin «Hora exacta», el programado sonaría otra vez más tarde.
    await _plugin.cancel(id: PhoneNotifications.timerEnd);
    await _plugin.show(
      id: PhoneNotifications.timerEnd,
      title: _texts.timerEnd,
      body: _texts.timerEndBody,
      notificationDetails: _end,
    );
  }

  @override
  Future<void> askToNotify() async {
    if (await _plugin.areNotificationsEnabled() ?? false) return;
    await _plugin.requestNotificationsPermission();
  }

  @override
  Future<bool> isPunctual() async =>
      await _plugin.canScheduleExactNotifications() ?? false;

  @override
  Future<void> askToBePunctual() => _plugin.requestExactAlarmsPermission();
}
