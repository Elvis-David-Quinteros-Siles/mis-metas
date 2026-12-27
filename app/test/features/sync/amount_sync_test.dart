import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

import '../../support/fake_server.dart';
import '../../support/goals.dart';
import '../../support/phone.dart';

/// Cantidades, duración e importantes entre dos teléfonos (RF-20 a RF-22).
void main() {
  late FakeServer servidor;
  late Phone uno;
  late Phone dos;
  var ahora = DateTime(2026, 12, 25, 10);
  final hoy = d('2026-12-25');
  const agua = GoalDraft(text: 'Agua', measure: Quantity(8, 'vasos'));

  setUp(() async {
    ahora = DateTime(2026, 12, 25, 10);
    servidor = FakeServer(() => ahora);
    uno = Phone.of(servidor, () => ahora);
    dos = Phone.of(servidor, () => ahora);
    await uno.local.saveOwner('ana');
    await dos.local.saveOwner('ana');
  });
  tearDown(() async {
    await uno.close();
    await dos.close();
  });

  Future<void> sincronizar(List<Phone> telefonos) async {
    for (final telefono in telefonos) {
      expect(await telefono.sync.run(), isA<Ok<void, Object>>());
    }
  }

  Future<String> compartida([GoalDraft borrador = agua]) async {
    final meta = await uno.create(borrador);
    await sincronizar([uno, dos]);
    return meta.id;
  }

  Future<void> esperarIguales() async {
    expect(await dos.only, await uno.only);
    expect(await uno.queue, isEmpty);
    expect(await dos.queue, isEmpty);
  }

  test('rf20.1 rf21.1 rf22.1 cómo se cuenta llega al otro teléfono', () async {
    final id = await compartida(agua.copyWith(important: true));
    expect((await dos.only).goal.details.measure, const Quantity(8, 'vasos'));
    expect((await dos.only).goal.details.important, isTrue);

    await dos.edit(
      id,
      (b) => b.copyWith(measure: () => const Minutes(20), important: false),
    );
    await sincronizar([dos, uno]);
    expect((await uno.only).goal.details.measure, const Minutes(20));
    expect((await uno.only).goal.details.important, isFalse);

    await uno.edit(id, (b) => b.copyWith(measure: () => null));
    await sincronizar([uno, dos]);
    expect((await dos.only).goal.details.measure, isNull);
    await esperarIguales();
  });

  test('s67 cantidad en uno y duración en otro: queda la última', () async {
    final id = await compartida(const GoalDraft(text: 'Leer'));
    await uno.edit(id, (b) => b.copyWith(measure: () => const Quantity(8)));
    await dos.edit(id, (b) => b.copyWith(measure: () => const Minutes(20)));
    await sincronizar([uno, dos, uno]);
    expect((await uno.only).goal.details.measure, const Minutes(20));
    await esperarIguales();
  });

  test('rf20.5 el ejemplo: 3 en un teléfono y 2 en otro son 5', () async {
    final id = await compartida();
    for (var i = 0; i < 3; i++) {
      await uno.goals.addAmount(id, hoy, 1);
    }
    await dos.goals.addAmount(id, hoy, 1);
    await dos.goals.addAmount(id, hoy, 1);
    expect((await uno.only).amountOn(hoy), 3);
    await sincronizar([uno, dos, uno]);
    expect((await uno.only).amountOn(hoy), 5);
    await esperarIguales();
  });

  test('rf20.5 lo recibido se junta con lo que falta enviar', () async {
    final id = await compartida();
    await uno.goals.addAmount(id, hoy, 3);
    await sincronizar([uno]);
    await dos.goals.addAmount(id, hoy, 2);
    await dos.repository.receive();
    expect((await dos.only).amountOn(hoy), 5);
    // Entre los dos llegan a la cantidad, y todavía no se envió nada más.
    await dos.goals.addAmount(id, hoy, 3);
    expect((await dos.only).statusOn(hoy), CheckInStatus.done);
    await sincronizar([dos, uno]);
    expect((await uno.only).statusOn(hoy), CheckInStatus.done);
    await esperarIguales();
  });

  test('rf20.3 escribir el número, restar y completar de una vez', () async {
    final id = await compartida();
    await uno.goals.setAmount(id, hoy, 6);
    expect((await uno.only).amountOn(hoy), 6);
    await uno.goals.addAmount(id, hoy, -1);
    expect((await uno.only).amountOn(hoy), 5);
    await uno.goals.toggle(id, hoy);
    expect((await uno.only).amountOn(hoy), 8);
    expect((await uno.only).statusOn(hoy), CheckInStatus.done);
    await uno.goals.setAmount(id, hoy, 0);
    expect((await uno.only).statusOn(hoy), CheckInStatus.none);
    await sincronizar([uno, dos]);
    await esperarIguales();
  });

  test('restar en cero o repetir el número no deja operaciones', () async {
    final id = await compartida();
    await uno.goals.addAmount(id, hoy, -1);
    await uno.goals.setAmount(id, hoy, 0);
    await uno.goals.setAmount(id, hoy, 4);
    await uno.goals.setAmount(id, hoy, 4);
    expect((await uno.queue).map((o) => o.type), ['addAmount']);
    expect(
      await uno.goals.addAmount(id, hoy.addDays(1), 1),
      const Err<void, GoalFailure>(GoalFailure.dateNotAllowed),
    );
  });

  test('rf20.6 cambiar la cantidad no modifica los días anteriores', () async {
    final id = await compartida();
    await uno.goals.addAmount(id, hoy, 5);
    ahora = DateTime(2026, 12, 26, 10);
    final manana = hoy.addDays(1);
    await uno.edit(id, (b) => b.copyWith(measure: () => const Quantity(5)));
    await uno.goals.addAmount(id, hoy, 1);
    await uno.goals.addAmount(id, manana, 5);
    final meta = await uno.only;
    expect(meta.targetOn(hoy, manana), 8);
    expect(meta.statusOn(hoy), CheckInStatus.none);
    expect(meta.statusOn(manana), CheckInStatus.done);
    await sincronizar([uno, dos]);
    await esperarIguales();
  });

  test('una suma rechazada se puede descartar', () async {
    final id = await compartida();
    await uno.goals.addAmount(id, hoy, 2);
    await sincronizar([uno]);
    servidor.forced['addAmount'] = {
      'data': {
        'addAmount': {
          'checkIn': null,
          'errors': [
            {'code': 'VALIDATION'},
          ],
        },
      },
    };
    await uno.goals.addAmount(id, hoy, 1);
    await sincronizar([uno]);
    servidor.forced.clear();
    await uno.repository.discardRejected();
    await sincronizar([uno]);
    expect((await uno.only).amountOn(hoy), 2);
  });

  for (final semilla in [1, 2, 3, 4, 5]) {
    test('rf20.5 con cortes al azar no se pierde ni se repite una suma '
        '($semilla)', () async {
      final azar = Random(semilla);
      final id = await compartida(
        const GoalDraft(text: 'Agua', measure: Quantity(200)),
      );
      var total = 0;
      for (var i = 0; i < 40; i++) {
        final telefono = azar.nextBool() ? uno : dos;
        final suma = 1 + azar.nextInt(3);
        await telefono.goals.addAmount(id, hoy, suma);
        total += suma;
        if (azar.nextInt(3) > 0) continue;
        servidor.loseNextAnswer = azar.nextBool();
        telefono.http.offline = azar.nextInt(4) == 0;
        await telefono.sync.run();
        telefono.http.offline = false;
      }
      servidor.loseNextAnswer = false;
      await sincronizar([uno, dos, uno]);
      expect((await uno.only).amountOn(hoy), total);
      await esperarIguales();
    });
  }
}
