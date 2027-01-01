import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

import '../../support/fake_server.dart';
import '../../support/goals.dart';
import '../../support/phone.dart';

/// Descansos, «Hoy no puedo» y «Empezar de nuevo» entre dos teléfonos.
void main() {
  late FakeServer servidor;
  late Phone uno;
  late Phone dos;
  late DateTime ahora;
  final hoy = d('2026-12-25');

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
      expect(await telefono.sync.run(), isA<Ok<void, SyncFailure>>());
    }
  }

  Future<Goal> compartida() async {
    final meta = await uno.create(const GoalDraft(text: 'Leer'));
    await sincronizar([uno, dos]);
    return meta;
  }

  test('rf16 lo hecho en un teléfono llega al otro', () async {
    final meta = await compartida();
    await uno.goals.setRest(hoy.addDays(1), resting: true);
    await uno.goals.setSkipped(meta.id, hoy, skipped: true);
    await uno.goals.restart(meta.id);
    await sincronizar([uno, dos]);
    final recibida = await dos.only;
    expect(recibida.restDays, {hoy.addDays(1)});
    expect(recibida.skipped, {hoy});
    expect(recibida.goal.restartedOn, hoy);
    expect(recibida, await uno.only);
    expect(await uno.queue, isEmpty);

    await dos.goals.setRest(hoy.addDays(1), resting: false);
    await dos.goals.setSkipped(meta.id, hoy, skipped: false);
    await sincronizar([dos, uno]);
    expect((await uno.only).restDays, isEmpty);
    expect((await uno.only).skipped, isEmpty);
  });

  test('rf26.1 una pausa sin internet llega al otro teléfono', () async {
    final meta = await compartida();
    await uno.goals.pause(meta.id, until: d('2027-01-03'));
    // Mientras tanto, otro cambio en el segundo teléfono.
    await dos.goals.edit(meta.id, const GoalDraft(text: 'Leer más'));
    await sincronizar([dos, uno, dos]);
    final recibida = (await dos.only).goal;
    expect(recibida.details.text, 'Leer más');
    expect(recibida.pauseAt(hoy), GoalPause(hoy, d('2027-01-03')));
    expect(recibida, (await uno.only).goal);

    await dos.goals.resume(meta.id);
    await sincronizar([dos, uno]);
    expect((await uno.only).goal.pauseAt(hoy), isNull);
    expect((await uno.only).goal.daysOn(hoy), everyDay);
  });

  test('rf16.2 marcar una meta quita «hoy no puedo»', () async {
    final meta = await compartida();
    await uno.goals.setSkipped(meta.id, hoy, skipped: true);
    await uno.goals.toggle(meta.id, hoy);
    expect((await uno.only).skipped, isEmpty);
    expect((await uno.only).statuses, {hoy: CheckInStatus.done});
    await sincronizar([uno, dos]);
    expect(await dos.only, await uno.only);
  });

  test('rf16.7 lo cumplido no se pierde con «hoy no puedo»', () async {
    final meta = await compartida();
    await uno.goals.toggle(meta.id, hoy);
    await uno.goals.setSkipped(meta.id, hoy, skipped: true);
    expect((await uno.only).statuses, {hoy: CheckInStatus.done});
    expect((await uno.only).skipped, isEmpty);
  });

  test('rf16.1 rf16.5 solo mañana, hoy y los 6 días anteriores', () async {
    final meta = await compartida();
    for (final (dias, permitido) in [
      (2, false),
      (1, true),
      (-6, true),
      (-7, false),
    ]) {
      final resultado = await uno.goals.setRest(
        hoy.addDays(dias),
        resting: true,
      );
      expect(
        resultado,
        permitido
            ? isA<Ok<void, GoalFailure>>()
            : const Err<void, GoalFailure>(GoalFailure.dateNotAllowed),
        reason: '$dias',
      );
    }
    for (final dias in [1, -7]) {
      expect(
        await uno.goals.setSkipped(meta.id, hoy.addDays(dias), skipped: true),
        const Err<void, GoalFailure>(GoalFailure.dateNotAllowed),
      );
    }
  });

  test('repetir lo mismo no deja otra operación', () async {
    final meta = await compartida();
    for (var i = 0; i < 2; i++) {
      await uno.goals.setRest(hoy, resting: true);
      await uno.goals.setSkipped(meta.id, hoy, skipped: true);
      await uno.goals.restart(meta.id);
    }
    expect((await uno.queue).map((o) => o.type), [
      'setRestDay',
      'recordCheckIn',
      'updateGoal',
    ]);
    // Quitar un descanso que no existe tampoco.
    await uno.goals.setRest(hoy.addDays(-1), resting: false);
    expect(await uno.queue, hasLength(3));
  });

  test('una operación sin meta rechazada no detiene a las demás', () async {
    await compartida();
    servidor.forced['setRestDay'] = {
      'data': {
        'setRestDay': {
          'restDay': null,
          'errors': [
            {'code': 'VALIDATION'},
          ],
        },
      },
    };
    await uno.goals.setRest(hoy, resting: true);
    await sincronizar([uno]);
    servidor.forced.clear();
    await uno.goals.setRest(hoy.addDays(-1), resting: true);
    await sincronizar([uno]);
    expect((await uno.queue).single.rejected, isTrue);
    expect(servidor.restDays.keys, ['2026-12-24']);

    await uno.repository.discardRejected();
    expect((await uno.only).restDays, {hoy.addDays(-1)});
    await sincronizar([uno]);
    expect((await uno.only).restDays, {hoy.addDays(-1)});
  });

  test('un descanso sin enviar vale más que el recibido', () async {
    await compartida();
    await dos.goals.setRest(hoy, resting: true);
    await sincronizar([dos]);
    await uno.goals.setRest(hoy, resting: true);
    await uno.goals.setRest(hoy, resting: false);
    await uno.repository.receive();
    expect((await uno.only).restDays, isEmpty);
    await sincronizar([uno, dos]);
    expect((await dos.only).restDays, isEmpty);
  });

  test('empezar de nuevo no se pierde si otro editó la meta', () async {
    final meta = await compartida();
    await uno.edit(meta.id, (b) => b.copyWith(text: 'Leer más'));
    await dos.goals.restart(meta.id);
    await sincronizar([uno, dos, uno]);
    expect((await uno.only).goal.restartedOn, hoy);
    expect((await uno.only).goal.details.text, 'Leer más');
    expect(await dos.only, await uno.only);
  });

  test('rf01.5 cerrar sesión borra los descansos', () async {
    await compartida();
    await uno.goals.setRest(hoy, resting: true);
    await uno.local.clear();
    expect(await uno.db.select(uno.db.restDays).get(), isEmpty);
    expect(await uno.db.readState(StateKey.revision), isNull);
  });
}
