import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/plant.dart';
import 'package:mismetas/features/progress/domain/progress.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

import '../../support/fake_server.dart';
import '../../support/goals.dart';
import '../../support/phone.dart';

/// Premios, retos y planta en un teléfono y entre dos.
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

  Future<Progress> progreso(Phone telefono) => telefono.progress.watch().first;

  Future<Goal> compartida() async {
    final meta = await uno.create(const GoalDraft(text: 'Leer'));
    await sincronizar([uno, dos]);
    return meta;
  }

  test('rf19.1 un reto con premio llega al otro teléfono', () async {
    final meta = await compartida();
    await uno.progress.startChallenge(meta.id, 21, reward: ' Un desayuno ');
    await sincronizar([uno, dos]);
    final recibido = await progreso(dos);
    final reto = recibido.activeChallenge(meta.id)!;
    expect((reto.days, reto.startedOn), (21, hoy));
    expect(recibido.rewardOfChallenge(reto.id)!.text, 'Un desayuno');
    expect(recibido.challenges, (await progreso(uno)).challenges);
    expect(await uno.queue, isEmpty);
  });

  test('rf19.4 un solo reto activo, que se puede dejar', () async {
    final meta = await compartida();
    await uno.progress.startChallenge(meta.id, 21);
    await uno.progress.startChallenge(meta.id, 30);
    final reto = (await progreso(uno)).challenges.single;
    expect(reto.days, 21);
    await uno.progress.leaveChallenge(reto);
    await uno.progress.finishChallenge(reto);
    await sincronizar([uno, dos]);
    expect((await progreso(dos)).activeChallenge(meta.id), isNull);
    expect(
      (await progreso(dos)).challenges.single,
      reto.ended(ChallengeEnding.left, hoy),
    );
    // Se puede empezar otro.
    await dos.progress.startChallenge(meta.id, 30);
    await sincronizar([dos, uno]);
    expect((await progreso(uno)).activeChallenge(meta.id)!.days, 30);
  });

  test('s77 dos teléfonos empiezan un reto sin internet', () async {
    final meta = await compartida();
    await uno.progress.startChallenge(meta.id, 21, reward: 'De uno');
    await dos.progress.startChallenge(meta.id, 30, reward: 'De dos');
    final deUno = (await progreso(uno)).challenges.single;
    await sincronizar([uno, dos, uno]);
    for (final telefono in [uno, dos]) {
      final visto = await progreso(telefono);
      // Vale el primero que llegó; en el premio gana el último.
      expect(visto.challenges, [deUno]);
      expect(visto.rewards.single.text, 'De dos');
      expect(visto.rewards.single.challengeId, deUno.id);
      expect(await telefono.queue, isEmpty);
    }
  });

  test('s77 dejar el reto que se adoptó deja ese mismo', () async {
    final meta = await compartida();
    await uno.progress.startChallenge(meta.id, 21);
    await dos.progress.startChallenge(meta.id, 30);
    await dos.progress.leaveChallenge((await progreso(dos)).challenges.single);
    await sincronizar([uno, dos, uno]);
    expect((await progreso(uno)).activeChallenge(meta.id), isNull);
    expect((await progreso(uno)).challenges, (await progreso(dos)).challenges);
  });

  test('s77 terminar el propio no termina el que se adoptó', () async {
    final meta = await compartida();
    await uno.progress.startChallenge(meta.id, 30);
    await dos.progress.startChallenge(meta.id, 21);
    await dos.progress.finishChallenge((await progreso(dos)).challenges.single);
    await sincronizar([uno, dos, uno]);
    expect((await progreso(uno)).activeChallenge(meta.id)!.days, 30);
    expect((await progreso(dos)).activeChallenge(meta.id)!.days, 30);
  });

  test('s76 un reto terminado sin enviar sigue terminado', () async {
    final meta = await compartida();
    await uno.progress.startChallenge(meta.id, 21);
    await sincronizar([uno]);
    // El otro cambio llega mientras se termina el reto.
    servidor.beforeAnswer = (tipo) async {
      if (tipo != 'changes') return;
      servidor.beforeAnswer = null;
      await uno.progress.finishChallenge(
        (await progreso(uno)).challenges.single,
      );
    };
    await uno.db.forgetRevision();
    await uno.repository.receive();
    expect(servidor.beforeAnswer, isNull);
    expect(
      (await progreso(uno)).challenges.single.ending,
      ChallengeEnding.finished,
    );
  });

  test(
    'rf18.5 un premio se escribe, se cambia, se disfruta y se quita',
    () async {
      final meta = await compartida();
      final logro = (goalId: meta.id, milestone: 7);
      await uno.progress.saveAchievementReward(logro, 'Cine');
      await uno.progress.saveAchievementReward(logro, 'Cine');
      expect(await uno.queue, hasLength(1));
      await uno.progress.saveAchievementReward(logro, 'Un libro');
      await sincronizar([uno, dos]);
      final premio = (await progreso(dos)).rewardOf(logro)!;
      expect(premio.text, 'Un libro');
      await dos.progress.enjoy(premio);
      await sincronizar([dos, uno]);
      expect((await progreso(uno)).rewardOf(logro)!.enjoyedOn, hoy);
      await uno.progress.removeReward(premio);
      await sincronizar([uno, dos]);
      expect((await progreso(dos)).rewards, isEmpty);
      // Se puede volver a escribir.
      await dos.progress.saveAchievementReward(logro, 'Un viaje');
      await sincronizar([dos, uno]);
      expect((await progreso(uno)).rewardOf(logro)!.text, 'Un viaje');
    },
  );

  test('rf18.5 un premio necesita de 1 a 120 caracteres', () async {
    final meta = await compartida();
    final logro = (goalId: meta.id, milestone: 7);
    expect(
      await uno.progress.saveAchievementReward(logro, '  '),
      const Err<void, GoalFailure>(GoalFailure.textRequired),
    );
    expect(
      await uno.progress.saveAchievementReward(logro, 'a' * 121),
      const Err<void, GoalFailure>(GoalFailure.textTooLong),
    );
    expect(
      await uno.progress.startChallenge(meta.id, 21, reward: 'a' * 121),
      const Err<void, GoalFailure>(GoalFailure.textTooLong),
    );
    // Un emoji cuenta como un carácter, igual que en el servidor.
    expect(
      await uno.progress.saveAchievementReward(logro, '😀' * 120),
      isA<Ok<void, GoalFailure>>(),
    );
  });

  test('una meta que ya no está no admite retos', () async {
    expect(
      await uno.progress.startChallenge('otra', 21),
      const Err<void, GoalFailure>(GoalFailure.notFound),
    );
  });

  test('s65 eliminar una meta limpia lo suyo y no encoge la planta', () async {
    final meta = await compartida();
    for (var i = 0; i < 3; i++) {
      ahora = DateTime(2026, 12, 25 + i, 10);
      await uno.goals.toggle(meta.id, hoy.addDays(i));
    }
    await uno.progress.startChallenge(meta.id, 21, reward: 'Un libro');
    await uno.progress.markCelebrated([(goalId: meta.id, milestone: 7)]);
    await uno.goals.delete(meta.id);
    await sincronizar([uno, dos]);
    expect((await progreso(dos)).plant, const Plant(3));
    servidor.purge(meta.id);
    await sincronizar([uno, dos]);
    for (final telefono in [uno, dos]) {
      expect(await progreso(telefono), const Progress(purgedDays: 3));
      expect((await progreso(telefono)).plant, const Plant(3));
    }
  });

  test('s92 lo alcanzado en otro teléfono no se celebra en este', () async {
    final meta = await compartida();
    for (var i = 0; i < 7; i++) {
      ahora = DateTime(2026, 12, 25 + i, 10);
      await uno.goals.toggle(meta.id, hoy.addDays(i));
    }
    final logro = (goalId: meta.id, milestone: 7);
    expect((await progreso(uno)).toCelebrate.map((l) => l.key), [logro]);
    await sincronizar([uno, dos]);
    expect((await progreso(dos)).toCelebrate, isEmpty);
    expect((await progreso(dos)).reachedAchievements, 1);
  });

  test('un reto rechazado se puede descartar con su premio', () async {
    final meta = await compartida();
    servidor.forced['startChallenge'] = {
      'data': {
        'startChallenge': {
          'challenge': null,
          'errors': [
            {'code': 'VALIDATION'},
          ],
        },
      },
    };
    await uno.progress.startChallenge(meta.id, 21, reward: 'Un libro');
    await sincronizar([uno]);
    expect((await uno.queue).first.rejected, isTrue);
    servidor.forced.clear();
    await uno.repository.discardRejected();
    await sincronizar([uno]);
    expect((await progreso(uno)).challenges, isEmpty);
    expect((await progreso(uno)).rewards, isEmpty);
    expect(await uno.queue, isEmpty);
  });

  test('rf01.5 cerrar sesión borra premios, retos y celebraciones', () async {
    final meta = await compartida();
    await uno.progress.startChallenge(meta.id, 21, reward: 'Un libro');
    await uno.progress.markCelebrated([(goalId: meta.id, milestone: 7)]);
    await uno.local.clear();
    expect(await progreso(uno), const Progress());
  });

  test('rf19 un reto nuevo se ve enseguida, también con Hoy abierto', () async {
    final meta = await uno.create(const GoalDraft(text: 'Leer'));
    final hoyAbierto = uno.goals.watchGoals().listen((_) {});
    addTearDown(hoyAbierto.cancel);
    await pumpEventQueue();
    final retos = <int>[];
    final planta = uno.progress.watch().listen(
      (p) => retos.add(p.challenges.length),
    );
    addTearDown(planta.cancel);
    await pumpEventQueue();
    await uno.progress.startChallenge(meta.id, 21);
    for (var i = 0; i < 50 && (retos.lastOrNull ?? 0) == 0; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(retos.last, 1);
  });
}
