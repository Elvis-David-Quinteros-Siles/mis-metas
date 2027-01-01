import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/ids.dart';
import 'package:mismetas/features/planner/data/planner_repository_impl.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';
import 'package:mismetas/features/reminders/data/reminders_repository_impl.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';
import 'package:mismetas/features/reminders/domain/reminder_use_cases.dart';
import 'package:mismetas/features/reminders/presentation/reminders_cubit.dart';

import '../../support/fake_reminders.dart';
import '../../support/fake_server.dart';
import '../../support/goals.dart';
import '../../support/phone.dart';

void main() {
  late FakeServer servidor;
  late Phone uno;
  late Phone dos;
  RemindersRepositoryImpl avisos(Phone t) =>
      RemindersRepositoryImpl(t.db, newUuidV7);
  Future<ReminderSettings> horario(Phone t) => avisos(t).watchSettings().first;
  const temprano = ReminderSettings(morningTime: ReminderTime(6, 15));

  setUp(() async {
    DateTime ahora() => DateTime(2026, 12, 25, 10);
    servidor = FakeServer(ahora);
    uno = Phone.of(servidor, ahora);
    dos = Phone.of(servidor, ahora);
    await uno.local.saveOwner('ana');
    await dos.local.saveOwner('ana');
  });
  tearDown(() async {
    await uno.close();
    await dos.close();
  });

  test('rf06.1 un horario cambiado llega al otro teléfono', () async {
    expect(await horario(dos), const ReminderSettings());
    await avisos(uno).saveSettings(temprano);
    expect(await horario(uno), temprano);
    await uno.sync.run();
    await dos.sync.run();
    expect(await horario(dos), temprano);
    expect(await uno.queue, isEmpty);
  });

  test('rf31.5 una fecha guardada se programa sola', () async {
    final telefono = FakePhoneReminders();
    final cubit = RemindersCubit(
      ReminderUseCases(
        avisos(uno),
        uno.goalsRepository,
        PlannerRepositoryImpl(uno.db, newUuidV7),
        telefono,
        uno.now,
      ),
    )..start();
    addTearDown(cubit.close);
    Future<void> hasta(bool Function() listo) async {
      for (var i = 0; i < 100 && !listo(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    await uno.planner.addDate(
      DateDraft(
        name: 'Mamá',
        date: d('1960-12-28'),
        yearly: true,
        remindBefore: 1,
      ),
    );
    await hasta(() => telefono.plan.isNotEmpty);
    expect(telefono.plan.single.at, DateTime(2026, 12, 27, 7, 40));
    final fecha = (await uno.planner.watch().first).dates.single;
    await uno.planner.removeDate(fecha);
    await hasta(() => telefono.plan.isEmpty);
    expect(telefono.plan, isEmpty);
  });

  test('lo que falta enviar no se pierde al recibir', () async {
    await avisos(uno).saveSettings(temprano);
    await uno.sync.run();
    servidor.beforeAnswer = (tipo) async {
      if (tipo != 'changes') return;
      servidor.beforeAnswer = null;
      await avisos(dos).saveSettings(temprano.copyWith(eveningEnabled: false));
    };
    await dos.sync.run();
    expect((await horario(dos)).eveningEnabled, isFalse);
    await dos.sync.run();
    await uno.sync.run();
    expect((await horario(uno)).eveningEnabled, isFalse);
  });

  test('s31 descartar un horario rechazado vuelve al de la cuenta', () async {
    servidor.forced['updateReminders'] = {
      'data': {
        'updateReminders': {
          'errors': [
            {'code': 'VALIDATION'},
          ],
        },
      },
    };
    await avisos(uno).saveSettings(temprano);
    await uno.sync.run();
    expect((await uno.queue).single.rejected, isTrue);
    await uno.sync.discardRejected();
    expect(await horario(uno), const ReminderSettings());
  });

  test('p12 la privacidad y la hora exacta no salen del teléfono', () async {
    const opciones = PhoneReminderOptions(showGoals: true, exact: true);
    await avisos(uno).saveOptions(opciones);
    expect(await avisos(uno).watchOptions().first, opciones);
    expect(await uno.queue, isEmpty);
    expect(await avisos(uno).wasOffered(), isFalse);
    await avisos(uno).saveOffered();
    expect(await avisos(uno).wasOffered(), isTrue);
    await uno.local.clear();
    expect(
      await avisos(uno).watchOptions().first,
      const PhoneReminderOptions(),
    );
  });
}
