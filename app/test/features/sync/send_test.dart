import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

import '../../support/fake_server.dart';
import '../../support/goals.dart';
import '../../support/phone.dart';

Matcher falla(SyncFailure esperada) =>
    isA<Err<void, SyncFailure>>().having((e) => e.failure, 'motivo', esperada);
final bien = isA<Ok<void, SyncFailure>>();

void main() {
  late FakeServer servidor;
  late Phone telefono;
  late DateTime ahora;
  final hoy = d('2026-12-25');

  setUp(() async {
    ahora = DateTime(2026, 12, 25, 10);
    servidor = FakeServer(() => ahora);
    telefono = Phone.of(servidor, () => ahora);
    await telefono.local.saveOwner('ana');
  });
  tearDown(() => telefono.close());

  test('rf12.1 envía en orden y vacía la cola', () async {
    final meta = await telefono.create(const GoalDraft(text: 'Leer'));
    await telefono.goals.toggle(meta.id, hoy);
    await telefono.edit(meta.id, (b) => b.copyWith(text: 'Leer más'));
    await telefono.goals.delete(meta.id);
    await telefono.goals.restore(meta.id);

    expect(await telefono.sync.run(), bien);
    expect(servidor.received.map((o) => o.type), [
      'createGoal',
      'recordCheckIn',
      'updateGoal',
      'deleteGoal',
      'restoreGoal',
    ]);
    expect(await telefono.queue, isEmpty);
    expect(servidor.goals[meta.id]!['text'], 'Leer más');
    expect(servidor.checkIns.values.single['status'], 'DONE');
    final local = await telefono.only;
    expect(local.goal.revision, servidor.revision);
    expect(local.statuses, {hoy: CheckInStatus.done});
  });

  test('s14 dos ediciones seguidas sin internet no chocan', () async {
    final meta = await telefono.create(const GoalDraft(text: 'Leer'));
    await telefono.edit(meta.id, (b) => b.copyWith(text: 'Leer más'));
    await telefono.edit(meta.id, (b) => b.copyWith(cue: 'La cena'));
    await telefono.sync.run();
    expect(servidor.received, hasLength(3));
    expect((await telefono.only).goal.details.cue, 'La cena');
    expect(servidor.goals[meta.id]!['cue'], 'La cena');
  });

  test('s14 una edición hecha durante el envío no se pierde', () async {
    final meta = await telefono.create(const GoalDraft(text: 'Leer'));
    servidor.beforeAnswer = (tipo) async {
      servidor.beforeAnswer = null;
      await telefono.edit(meta.id, (b) => b.copyWith(text: 'Leer más'));
      await telefono.goals.toggle(meta.id, hoy);
    };
    await telefono.sync.run();
    expect(servidor.received.map((o) => o.type), [
      'createGoal',
      'updateGoal',
      'recordCheckIn',
    ]);
    expect((await telefono.only).goal.details.text, 'Leer más');
    expect(servidor.goals[meta.id]!['text'], 'Leer más');
  });

  test('rf12.1 una respuesta perdida no crea duplicados', () async {
    final meta = await telefono.create(const GoalDraft(text: 'Leer'));
    await telefono.goals.toggle(meta.id, hoy);
    servidor.loseNextAnswer = true;
    expect(await telefono.sync.run(), falla(SyncFailure.offline));
    expect(await telefono.queue, hasLength(2));

    expect(await telefono.sync.run(), bien);
    final [primera, repetida, _] = servidor.received;
    expect(repetida, primera);
    expect(servidor.goals, hasLength(1));
    expect(servidor.revision, 2);
    expect(await telefono.queue, isEmpty);
  });

  test('rf12.1 sin conexión todo queda en la cola', () async {
    await telefono.create(const GoalDraft(text: 'Leer'));
    telefono.http.offline = true;
    expect(await telefono.sync.run(), falla(SyncFailure.offline));
    expect(await telefono.queue, hasLength(1));
    expect(await telefono.active, hasLength(1));
  });

  test('rf12.1 si el servidor falla, la operación se conserva', () async {
    await telefono.create(const GoalDraft(text: 'Leer'));
    servidor.forced['createGoal'] = {
      'errors': [
        {
          'extensions': {'classification': 'INTERNAL_ERROR'},
        },
      ],
    };
    expect(await telefono.sync.run(), falla(SyncFailure.unavailable));
    expect((await telefono.queue).single.rejected, isFalse);
  });

  test('s27 crear una meta que ya existe la da por creada', () async {
    final meta = await telefono.create(const GoalDraft(text: 'Leer'));
    servidor.loseNextAnswer = true;
    await telefono.sync.run();
    // El servidor olvida las operaciones después de 90 días.
    servidor.forgetOperations();
    await telefono.sync.run();
    expect(await telefono.queue, isEmpty);
    expect((await telefono.only).goal.id, meta.id);
    expect((await telefono.only).goal.revision, 1);
  });

  test('s17 sobre una meta eliminada se descarta sin molestar', () async {
    final meta = await telefono.create(const GoalDraft(text: 'Leer'));
    await telefono.sync.run();
    servidor.goals.remove(meta.id);
    await telefono.goals.toggle(meta.id, hoy);
    expect(await telefono.sync.run(), bien);
    expect(await telefono.queue, isEmpty);
  });

  test('s13 el registro adopta el id del servidor', () async {
    final meta = await telefono.create(const GoalDraft(text: 'Leer'));
    await telefono.sync.run();
    servidor.checkIns['${meta.id} $hoy'] = {
      'id': 'del-otro-telefono',
      'goalId': meta.id,
      'localDate': '$hoy',
      'status': 'MINIMAL',
      'skipped': false,
      'amount': 0,
      'target': null,
      'revision': ++servidor.revision,
    };
    await telefono.goals.toggle(meta.id, hoy);
    await telefono.sync.run();
    final fila = await telefono.db.select(telefono.db.checkIns).getSingle();
    expect(fila.id, 'del-otro-telefono');
    expect(fila.status, 'DONE');
    expect(fila.revision, servidor.revision);
  });

  group('un cambio rechazado', () {
    const rechazo = {
      'data': {
        'createGoal': {
          'goal': null,
          'errors': [
            {'code': 'VALIDATION'},
          ],
        },
      },
    };

    test('no se reintenta solo ni detiene a las demás metas', () async {
      final mala = await telefono.create(const GoalDraft(text: 'Mala'));
      servidor.forced['createGoal'] = rechazo;
      await telefono.sync.run();
      servidor.forced.clear();
      await telefono.goals.toggle(mala.id, hoy);
      final buena = await telefono.create(const GoalDraft(text: 'Buena'));

      expect(await telefono.sync.run(), bien);
      expect(servidor.goals.keys, [buena.id]);
      expect(
        await telefono.sync.watchPending().first,
        const PendingChanges(waiting: 1, rejected: 1),
      );
      expect(await telefono.active, hasLength(2));
    });

    test('se puede reintentar, con lo que esperaba detrás', () async {
      final meta = await telefono.create(const GoalDraft(text: 'Leer'));
      await telefono.goals.toggle(meta.id, hoy);
      servidor.forced['createGoal'] = rechazo;
      await telefono.sync.run();
      expect(servidor.received, hasLength(1));

      servidor.forced.clear();
      await telefono.sync.retryRejected();
      await telefono.sync.run();
      expect(await telefono.queue, isEmpty);
      expect(servidor.goals.keys, [meta.id]);
      expect(servidor.checkIns, hasLength(1));
    });

    test('una petición mal formada también se aparta', () async {
      await telefono.create(const GoalDraft(text: 'Leer'));
      servidor.forced['createGoal'] = {
        'errors': [
          {
            'extensions': {'classification': 'BAD_REQUEST'},
          },
        ],
      };
      expect(await telefono.sync.run(), bien);
      expect((await telefono.queue).single.rejected, isTrue);
    });
  });

  test('s10 la zona horaria se envía solo cuando cambia', () async {
    await telefono.sync.run();
    await telefono.sync.run();
    expect(servidor.timeZones, ['America/La_Paz']);
    telefono.timeZone = 'Europe/Madrid';
    await telefono.sync.run();
    expect(servidor.timeZones, ['America/La_Paz', 'Europe/Madrid']);
  });

  test('s11 cerrar sesión durante el envío no deja nada guardado', () async {
    await telefono.create(const GoalDraft(text: 'Leer'));
    servidor.beforeAnswer = (tipo) async {
      if (tipo == 'createGoal') await telefono.local.clear();
    };
    await telefono.sync.run();
    expect(await telefono.db.select(telefono.db.goals).get(), isEmpty);
  });

  test('rf12.1 avisa solo cuando vuelve la conexión', () async {
    var veces = 0;
    final escucha = telefono.sync.reconnected.listen((_) => veces++);
    telefono.online
      ..add(true)
      ..add(false)
      ..add(false)
      ..add(true)
      ..add(true);
    await pumpEventQueue();
    expect(veces, 1);
    await escucha.cancel();
  });
}
