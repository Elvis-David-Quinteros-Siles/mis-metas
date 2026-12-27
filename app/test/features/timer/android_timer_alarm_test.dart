import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/phone_notifications.dart';
import 'package:mismetas/features/reminders/data/android_reminders.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';
import 'package:mismetas/features/timer/data/android_timer_alarm.dart';
import 'package:mismetas/features/timer/domain/goal_timer.dart';

import '../../support/goals.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final llamadas = <MethodCall>[];
  final inicio = DateTime(2100, 1, 1, 10);
  var exacto = true;
  var visibles = <int>[];
  late PhoneNotifications avisos;
  late AndroidTimerAlarm alarma;

  final timer = GoalTimer(
    goalId: 'meta-secreta',
    date: d('2100-01-01'),
    duration: const Duration(minutes: 20),
    accumulated: const Duration(minutes: 5),
    runningSince: inicio,
  );

  setUp(() {
    llamadas.clear();
    exacto = true;
    visibles = [];
    avisos = PhoneNotifications(AndroidFlutterLocalNotificationsPlugin());
    alarma = AndroidTimerAlarm(avisos, () => inicio);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (llamada) async {
        llamadas.add(llamada);
        return switch (llamada.method) {
          'initialize' => true,
          'canScheduleExactNotifications' => exacto,
          'getActiveNotifications' => [
            for (final id in visibles) {'id': id},
          ],
          'pendingNotificationRequests' => [
            for (final id in [7, PhoneNotifications.timerEnd]) {'id': id},
          ],
          _ => null,
        };
      },
    );
  });

  Map<Object?, Object?> datos(String metodo) =>
      llamadas.lastWhere((l) => l.method == metodo).arguments
          as Map<Object?, Object?>;
  List<Object?> quitados() => [
    for (final l in llamadas)
      if (l.method == 'cancel') (l.arguments as Map<Object?, Object?>)['id'],
  ];

  test('rf21.4 programa el final y Android dibuja la cuenta atrás', () async {
    await alarma.schedule(timer);
    final fin = inicio.add(const Duration(minutes: 15));
    expect(
      DateTime.parse('${datos('zonedSchedule')['scheduledDateTime']}Z'),
      fin.toUtc(),
    );
    final cuenta = datos('show')['platformSpecifics']! as Map<Object?, Object?>;
    expect(cuenta['when'], fin.millisecondsSinceEpoch);
    expect(cuenta['chronometerCountDown'], isTrue);
    expect(cuenta['timeoutAfter'], 15 * 60 * 1000);
    // Un aviso se ve con el teléfono bloqueado.
    expect('${llamadas.map((l) => l.arguments)}', isNot(contains('secreta')));
  });

  test(
    's80 sin «Hora exacta» se programa igual, aunque llegue tarde',
    () async {
      String modo() =>
          (datos('zonedSchedule')['platformSpecifics']!
                  as Map<Object?, Object?>)['scheduleMode']!
              as String;
      await alarma.schedule(timer);
      expect(modo(), 'exactAllowWhileIdle');
      exacto = false;
      await alarma.schedule(timer);
      expect(modo(), 'inexactAllowWhileIdle');
    },
  );

  test('rf21.2 pausar o terminar quita los dos avisos', () async {
    const ambos = [
      PhoneNotifications.timerEnd,
      PhoneNotifications.timerRunning,
    ];
    await alarma.cancel();
    expect(quitados(), ambos);
    llamadas.clear();
    await alarma.schedule(timer.paused(inicio));
    expect(quitados(), ambos);
  });

  test('rf21.4 al terminar con la app abierta suena una sola vez', () async {
    await alarma.ring();
    expect(datos('show')['id'], PhoneNotifications.timerEnd);
    llamadas.clear();
    visibles = [PhoneNotifications.timerEnd];
    await alarma.ring();
    expect(llamadas.map((l) => l.method), isNot(contains('show')));
  });

  test('rf21.4 empezar otro quita el final del anterior', () async {
    await alarma.schedule(timer);
    final metodos = [for (final l in llamadas) l.method];
    expect(quitados(), [PhoneNotifications.timerEnd]);
    expect(
      metodos.indexOf('cancel'),
      lessThan(metodos.indexOf('zonedSchedule')),
    );
  });

  test('rf21.3 abrir la app no borra el aviso del temporizador', () async {
    visibles = [8, PhoneNotifications.timerRunning];
    await AndroidReminders(avisos)
        .replace(const [], const PhoneReminderOptions());
    expect(quitados(), [7, 8]);
  });
}
