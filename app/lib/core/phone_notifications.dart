import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Los avisos de Android, compartidos por recordatorios y temporizador.
class PhoneNotifications {
  PhoneNotifications(this.plugin);

  final AndroidFlutterLocalNotificationsPlugin plugin;
  final _tapped = StreamController<int?>.broadcast();
  Future<void>? _ready;

  static const timerEnd = 1000001;
  static const timerRunning = 1000002;
  static const _timer = {timerEnd, timerRunning};

  /// La persona tocó un recordatorio con la app abierta.
  Stream<void> get reminderTapped =>
      _tapped.stream.where((id) => !_isTimer(id));

  Stream<void> get timerTapped => _tapped.stream.where(_isTimer);

  static bool _isTimer(int? id) => _timer.contains(id);

  Future<void> initialize() => _ready ??= plugin.initialize(
    settings: const AndroidInitializationSettings('ic_notification'),
    onDidReceiveNotificationResponse: (response) => _tapped.add(response.id),
  );

  /// El temporizador sigue aunque los recordatorios empiecen de nuevo.
  Future<void> cancelReminders() async {
    final ids = {
      for (final pending in await plugin.pendingNotificationRequests())
        pending.id,
      for (final shown in await plugin.getActiveNotifications()) ?shown.id,
    };
    for (final id in ids.difference(_timer)) {
      await plugin.cancel(id: id);
    }
  }
}
