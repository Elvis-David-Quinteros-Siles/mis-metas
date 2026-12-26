import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

import '../../support/fake_server.dart';
import '../../support/goals.dart';
import '../../support/phone.dart';

/// Dos teléfonos con la misma cuenta.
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

  Future<void> esperarIguales() async {
    expect(await dos.active, await uno.active);
    expect(await dos.deleted, await uno.deleted);
    expect(await uno.queue, isEmpty);
    expect(await dos.queue, isEmpty);
  }

  /// Una meta que ya está en los dos teléfonos.
  Future<Goal> compartida([
    GoalDraft borrador = const GoalDraft(text: 'Leer'),
  ]) async {
    final meta = await uno.create(borrador);
    await sincronizar([uno, dos]);
    return meta;
  }

  test('rf12.2 lo hecho en un teléfono aparece en el otro', () async {
    final meta = await uno.create(
      const GoalDraft(
        text: 'Leer',
        days: {1, 3, 5},
        dayPart: DayPart.night,
        cue: 'La cena',
        why: 'Me relaja',
        minimalVersion: '1 página',
      ),
    );
    await uno.goals.recordMinimal(meta.id, hoy);
    expect(await dos.sync.isFirstDownload(), isTrue);
    await sincronizar([uno, dos]);
    expect(await dos.sync.isFirstDownload(), isFalse);
    final recibida = await dos.only;
    expect(recibida.goal.details, meta.details);
    expect(recibida.goal.schedules, meta.schedules);
    expect(recibida.statuses, {hoy: CheckInStatus.minimal});
    await esperarIguales();

    await dos.goals.delete(meta.id);
    await sincronizar([dos, uno]);
    expect(await uno.active, isEmpty);
    expect(await uno.deleted, hasLength(1));
    await esperarIguales();
  });

  test(
    'rf12.2 cada campo editado en un teléfono distinto se conserva',
    () async {
      final meta = await compartida();
      await uno.edit(meta.id, (b) => b.copyWith(text: 'Leer más'));
      await dos.edit(meta.id, (b) => b.copyWith(cue: 'La cena', days: {1, 2}));
      await sincronizar([uno, dos, uno]);
      final goal = (await dos.only).goal;
      expect(goal.details.text, 'Leer más');
      expect(goal.details.cue, 'La cena');
      expect(goal.daysOn(hoy), {1, 2});
      await esperarIguales();
    },
  );

  test('rf12.2 si editan el mismo campo, queda el último que llega', () async {
    final meta = await compartida();
    await uno.edit(meta.id, (b) => b.copyWith(text: 'Desde uno'));
    await dos.edit(meta.id, (b) => b.copyWith(text: 'Desde dos'));
    await sincronizar([uno, dos, uno]);
    expect((await uno.only).goal.details.text, 'Desde dos');
    await esperarIguales();
  });

  test('s15 el conflicto se reintenta con otro id', () async {
    final meta = await compartida();
    await uno.edit(meta.id, (b) => b.copyWith(text: 'Desde uno'));
    await dos.edit(meta.id, (b) => b.copyWith(text: 'Desde dos'));
    await sincronizar([uno]);
    servidor.received.clear();
    await sincronizar([dos]);
    expect(servidor.received.map((o) => o.type), ['updateGoal', 'updateGoal']);
    expect(servidor.received.map((o) => o.id).toSet(), hasLength(2));
  });

  test('un segundo choque seguido espera al próximo intento', () async {
    final meta = await compartida();
    await dos.edit(meta.id, (b) => b.copyWith(text: 'Desde dos'));
    servidor.goals[meta.id]!['revision'] = ++servidor.revision;
    servidor.beforeAnswer = (tipo) async {
      if (tipo == 'updateGoal') {
        servidor.goals[meta.id]!['revision'] = ++servidor.revision;
      }
    };
    expect(await dos.sync.run(), isA<Err<void, SyncFailure>>());
    expect(
      servidor.received.where((o) => o.type == 'updateGoal'),
      hasLength(2),
    );
    servidor.beforeAnswer = null;
    await sincronizar([dos, uno]);
    expect((await uno.only).goal.details.text, 'Desde dos');
    await esperarIguales();
  });

  test('s28 editar en uno y borrar en el otro conserva ambas cosas', () async {
    final meta = await compartida();
    await uno.goals.delete(meta.id);
    await dos.edit(meta.id, (b) => b.copyWith(text: 'Leer más'));
    await sincronizar([uno, dos, uno]);
    expect(await dos.active, isEmpty);
    expect((await uno.deleted).single.details.text, 'Leer más');
    await esperarIguales();
  });

  test('s13 marcar el mismo día en los dos deja un solo registro', () async {
    final meta = await compartida();
    await uno.goals.toggle(meta.id, hoy);
    await dos.goals.toggle(meta.id, hoy);
    await sincronizar([uno, dos, uno]);
    expect(servidor.checkIns, hasLength(1));
    await dos.goals.toggle(meta.id, hoy);
    await sincronizar([dos, uno]);
    expect((await uno.only).statuses, {hoy: CheckInStatus.none});
    await esperarIguales();
  });

  test('una meta eliminada desaparece, con lo que faltaba enviar', () async {
    final meta = await compartida();
    await uno.goals.toggle(meta.id, hoy);
    await sincronizar([uno, dos]);
    servidor.purge(meta.id);
    await dos.edit(meta.id, (b) => b.copyWith(text: 'Tarde'));
    await dos.goals.toggle(meta.id, hoy);
    await sincronizar([dos]);
    expect(await dos.active, isEmpty);
    expect(await dos.queue, isEmpty);
    expect(await dos.db.select(dos.db.goalSchedules).get(), isEmpty);
    expect(await dos.db.select(dos.db.checkIns).get(), isEmpty);
  });

  test('varias páginas, con registros que llegan antes que su meta', () async {
    servidor.pageSize = 2;
    for (var i = 0; i < 3; i++) {
      final meta = await uno.create(GoalDraft(text: 'Meta $i'));
      await uno.goals.toggle(meta.id, hoy);
      // La meta queda con una revisión mayor que la de su registro.
      await uno.edit(meta.id, (b) => b.copyWith(cue: 'Después'));
    }
    await sincronizar([uno, dos]);
    expect(await dos.active, hasLength(3));
    expect(
      (await dos.active).map((g) => g.statuses[hoy]),
      everyElement(CheckInStatus.done),
    );
    await esperarIguales();
  });

  test('si se corta entre páginas, sigue desde la última guardada', () async {
    servidor.pageSize = 1;
    await uno.create(const GoalDraft(text: 'Una'));
    await uno.create(const GoalDraft(text: 'Otra'));
    await sincronizar([uno]);
    var paginas = 0;
    servidor.beforeAnswer = (tipo) async {
      if (tipo == 'changes' && ++paginas == 1) dos.http.offline = true;
    };
    expect(await dos.sync.run(), isA<Err<void, SyncFailure>>());
    expect(await dos.active, hasLength(1));
    dos.http.offline = false;
    await sincronizar([dos]);
    expect(paginas, 2);
    await esperarIguales();
  });

  test('lo marcado mientras llegan cambios no se pierde', () async {
    final meta = await compartida();
    await uno.goals.toggle(meta.id, hoy);
    await uno.edit(meta.id, (b) => b.copyWith(text: 'Leer más'));
    await sincronizar([uno]);
    servidor.beforeAnswer = (tipo) async {
      if (tipo != 'changes') return;
      servidor.beforeAnswer = null;
      await dos.goals.toggle(meta.id, hoy);
      await dos.goals.toggle(meta.id, hoy);
      await dos.edit(meta.id, (b) => b.copyWith(cue: 'La cena'));
      await dos.goals.delete(meta.id);
      await dos.goals.restore(meta.id);
    };
    await sincronizar([dos]);
    final local = await dos.only;
    expect(local.statuses, {hoy: CheckInStatus.none});
    expect(local.goal.details.text, 'Leer más');
    expect(local.goal.details.cue, 'La cena');
    await sincronizar([dos, uno]);
    expect((await uno.only).statuses, {hoy: CheckInStatus.none});
    await esperarIguales();
  });

  test('rf05.6 recuperar conserva la pausa si llega otro cambio', () async {
    final meta = await compartida();
    await uno.goals.delete(meta.id);
    await sincronizar([uno, dos]);
    ahora = DateTime(2026, 12, 29, 9);
    servidor.beforeAnswer = (tipo) async {
      if (tipo != 'changes') return;
      servidor.beforeAnswer = null;
      await dos.goals.restore(meta.id);
    };
    // Otro cambio llega mientras la recuperación espera su turno.
    servidor.goals[meta.id]!['cue'] = 'La cena';
    servidor.goals[meta.id]!['revision'] = ++servidor.revision;
    await sincronizar([dos]);
    expect((await dos.only).goal.details.cue, 'La cena');
    expect((await dos.only).goal.isScheduledOn(d('2026-12-27')), isFalse);
    expect((await dos.only).goal.isScheduledOn(d('2026-12-29')), isTrue);
  });

  test('s11 una página de otra cuenta no se guarda', () async {
    await uno.create(const GoalDraft(text: 'Leer'));
    await sincronizar([uno]);
    servidor.beforeAnswer = (tipo) async {
      if (tipo != 'changes') return;
      servidor.beforeAnswer = null;
      await dos.local.clear();
      await dos.local.saveOwner('beto');
    };
    await dos.sync.run();
    expect(await dos.active, isEmpty);
    expect(await dos.sync.isFirstDownload(), isTrue);
  });

  group('s31 descartar un cambio rechazado', () {
    Future<void> rechazar(String tipo, Phone telefono) async {
      servidor.forced[tipo] = {
        'data': {
          tipo: {
            'errors': [
              {'code': 'VALIDATION'},
            ],
          },
        },
      };
      await telefono.sync.run();
      servidor.forced.clear();
      expect((await telefono.queue).first.rejected, isTrue);
    }

    test('quita la meta que nunca llegó al servidor', () async {
      final buena = await compartida();
      final mala = await uno.create(const GoalDraft(text: 'Mala'));
      await uno.goals.toggle(mala.id, hoy);
      await rechazar('createGoal', uno);
      await uno.sync.discardRejected();
      await sincronizar([uno]);
      expect((await uno.only).goal.id, buena.id);
      await esperarIguales();
      expect(await uno.db.select(uno.db.checkIns).get(), isEmpty);
    });

    test('vuelve a lo guardado en la cuenta y conserva lo demás', () async {
      final meta = await compartida();
      await uno.goals.toggle(meta.id, hoy);
      await sincronizar([uno, dos]);
      await uno.edit(meta.id, (b) => b.copyWith(text: 'Mala'));
      await rechazar('updateGoal', uno);
      await uno.edit(meta.id, (b) => b.copyWith(cue: 'La cena'));
      await uno.sync.discardRejected();
      await sincronizar([uno, dos]);
      final goal = (await uno.only).goal;
      expect(goal.details.text, 'Leer');
      expect(goal.details.cue, 'La cena');
      expect((await uno.only).statuses, {hoy: CheckInStatus.done});
      await esperarIguales();
    });

    test('un registro vuelve a como estaba', () async {
      final meta = await compartida();
      final ayer = d('2026-12-24');
      servidor.goals[meta.id]!['createdOn'] = '2026-12-01';
      servidor.goals[meta.id]!['revision'] = ++servidor.revision;
      await uno.goals.toggle(meta.id, hoy);
      await sincronizar([uno]);
      await uno.goals.toggle(meta.id, hoy);
      await uno.goals.toggle(meta.id, ayer);
      await rechazar('recordCheckIn', uno);
      await uno.sync.discardRejected();
      await sincronizar([uno]);
      expect((await uno.only).statuses, {
        hoy: CheckInStatus.done,
        ayer: CheckInStatus.done,
      });
    });
  });
}
