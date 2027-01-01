import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/phone_notifications.dart';
import 'package:mismetas/features/reminders/data/android_reminders.dart';
import 'package:mismetas/features/reminders/domain/reminder_plan.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final llamadas = <MethodCall>[];
  late AndroidReminders avisos;

  setUp(() {
    llamadas.clear();
    avisos = AndroidReminders(
      PhoneNotifications(AndroidFlutterLocalNotificationsPlugin()),
    );
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (llamada) async {
        llamadas.add(llamada);
        return llamada.method == 'initialize' ? true : null;
      },
    );
  });

  List<String> metodos() => [for (final l in llamadas) l.method];
  Map<Object?, Object?> datos(MethodCall l) =>
      l.arguments as Map<Object?, Object?>;

  final manana = PlannedReminder(
    ReminderKind.morning,
    DateTime(2100, 1, 1, 7, 40),
    const ['Leer', 'Caminar'],
  );
  final noche = PlannedReminder(
    ReminderKind.evening,
    DateTime(2100, 1, 1, 20, 40),
    const ['Leer'],
  );
  final general = PlannedReminder(
    ReminderKind.morning,
    DateTime(2100, 1, 15, 7, 40),
    null,
  );
  const normal = PhoneReminderOptions();

  test('rf06.8 dice cuántas metas hay, no cuáles', () async {
    await avisos.replace([manana, noche], normal);
    final textos = llamadas
        .where((l) => l.method == 'zonedSchedule')
        .map((l) => datos(l)['body']);
    expect(textos, ['Hoy tienes 2 metas.', 'Todavía puedes marcar 1 meta.']);
    expect('${llamadas.map((l) => l.arguments)}', isNot(contains('Leer')));
  });

  test('rf06.8 las muestra si la persona lo activó', () async {
    await avisos.replace([manana], const PhoneReminderOptions(showGoals: true));
    expect(datos(llamadas.last)['body'], 'Leer, Caminar');
  });

  group('rf31.5 una fecha especial', () {
    PlannedReminder aviso(List<String> metas, List<DateNotice> fechas) =>
        PlannedReminder(ReminderKind.morning, manana.at, metas, dates: fechas);
    const mama = (name: 'Cumpleaños de mamá', daysLeft: 1);
    Future<Object?> texto(PlannedReminder aviso, {bool nombres = false}) async {
      await avisos.replace([aviso], PhoneReminderOptions(showGoals: nombres));
      return datos(llamadas.last)['body'];
    }

    test('rf06.8 no dice cuál es si la persona no lo activó', () async {
      expect(
        await texto(aviso(['Leer'], [mama])),
        'Hoy tienes 1 meta. Y hay una fecha especial que recordar.',
      );
      expect(
        await texto(aviso([], [mama])),
        'Hay una fecha especial que recordar.',
      );
      expect('${llamadas.map((l) => l.arguments)}', isNot(contains('mamá')));
    });

    test('dice cuál es y cuánto falta si lo activó', () async {
      expect(
        await texto(aviso(['Leer', 'Caminar'], [mama]), nombres: true),
        'Leer, Caminar\nMañana: Cumpleaños de mamá',
      );
      expect(
        await texto(
          aviso([], [
            (name: 'Boda', daysLeft: 0),
            (name: 'Viaje', daysLeft: 7),
          ]),
          nombres: true,
        ),
        'Hoy: Boda\nEn 7 días: Viaje',
      );
    });
  });

  test('rf06.9 el general empieza en su día y se repite cada 24 h', () async {
    await avisos.replace([general], normal);
    final llamada = llamadas.last;
    expect(llamada.method, 'periodicallyShowWithDuration');
    expect(datos(llamada)['calledAt'], general.at.millisecondsSinceEpoch);
    expect(datos(llamada)['repeatIntervalMilliseconds'], 86400000);
    expect(datos(llamada)['body'], 'Tus metas te esperan. Empieza con una.');
  });

  test('programa el instante correcto y según la hora exacta', () async {
    await avisos.replace([manana], normal);
    final primero = datos(llamadas.last);
    expect(
      DateTime.parse('${primero['scheduledDateTime']}Z'),
      manana.at.toUtc(),
    );
    Object? modo(MethodCall l) =>
        (datos(l)['platformSpecifics']! as Map)['scheduleMode'];
    expect(modo(llamadas.last), 'inexactAllowWhileIdle');
    await avisos.replace([manana], const PhoneReminderOptions(exact: true));
    expect(modo(llamadas.last), 'exactAllowWhileIdle');
  });

  test('solo toca lo que cambió', () async {
    await avisos.replace([manana, noche], normal);
    expect(metodos(), [
      'initialize',
      'pendingNotificationRequests',
      'getActiveNotifications',
      'zonedSchedule',
      'zonedSchedule',
    ]);
    llamadas.clear();
    await avisos.replace([manana, noche], normal);
    expect(llamadas, isEmpty);
    await avisos.replace([manana], normal);
    expect(metodos(), ['cancel']);
    expect(datos(llamadas.single)['id'], noche.id);
  });
}
